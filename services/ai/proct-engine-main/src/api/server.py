from __future__ import annotations

import asyncio
import base64
import gc
import hmac
import json
import os
import queue
import re
import shutil
import sys
import tempfile
import threading
import time
import uuid
from collections import OrderedDict
from contextlib import asynccontextmanager
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from urllib.parse import urlparse

import httpx
from fastapi import FastAPI, Header, HTTPException, Request
from fastapi.responses import JSONResponse
from starlette.datastructures import UploadFile

src_root = str(Path(__file__).resolve().parent.parent)
if src_root not in sys.path:
    sys.path.insert(0, src_root)

from pipelines.proctor import ExamProctor

_PROJECT_ROOT = Path(__file__).resolve().parent.parent.parent
_MAX_TRACKED_JOBS = 200
_TRANSIENT_WEBHOOK_STATUSES = {408, 425, 429, 500, 502, 503, 504}
_API_KEY = os.getenv("PROCTENGINE_API_KEY", "").strip()
_ALLOWED_CALLBACK_ORIGINS = [
    o.strip().rstrip("/").lower()
    for o in os.getenv("ALLOWED_CALLBACK_ORIGINS", "").split(",")
    if o.strip()
]
_WEBHOOK_MAX_RETRIES = int(os.getenv("WEBHOOK_MAX_RETRIES") or "5")
_WEBHOOK_TIMEOUT_SECONDS = int(os.getenv("WEBHOOK_TIMEOUT_SECONDS") or "60")
_MAX_CALLBACK_SCREENSHOTS = int(os.getenv("MAX_CALLBACK_SCREENSHOTS") or "15")


def _get_case_insensitive(d: dict, key: str, default=None):
    if not isinstance(d, dict):
        return default
    for k, v in d.items():
        if k.lower() == key.lower():
            return v
    return default


def _detect_object_backend_hint() -> str:
    pref = os.getenv("OBJECT_DETECTION_BACKEND", "auto").strip().lower()
    if pref == "disabled":
        return "disabled"
    tflite = Path(os.getenv("MEDIAPIPE_OBJECT_MODEL_PATH", str(_PROJECT_ROOT / "models" / "efficientdet_lite0.tflite")))
    yolo = _PROJECT_ROOT / "models" / "yolo26s_finetuned.pt"
    if pref in ("auto", "yolo") and yolo.is_file():
        return "yolo"
    if pref in ("auto", "mediapipe") and tflite.is_file():
        return "mediapipe"
    return "disabled"


@dataclass
class _AsyncProctorJob:
    job_id: str
    quiz_submission_id: str
    quiz_id: str
    student_user_id: str
    user_full_name: str
    video_path: Path
    captures_dir: Path
    temp_dir: Path
    callback_url: str


_job_queue: queue.Queue[_AsyncProctorJob | None] = queue.Queue()
_jobs_lock = threading.Lock()
_jobs: OrderedDict[str, dict[str, Any]] = OrderedDict()
_worker_thread: threading.Thread | None = None


def _update_job(job_id: str, **updates: Any) -> None:
    with _jobs_lock:
        if job_id not in _jobs:
            _jobs[job_id] = {"jobId": job_id}
        _jobs[job_id].update(updates)
        _jobs.move_to_end(job_id)
        while len(_jobs) > _MAX_TRACKED_JOBS:
            _jobs.popitem(last=False)


def _encode_captures(captured_files: list[Path]) -> list[dict[str, str]]:
    captures: list[dict[str, str]] = []
    for path in captured_files[: max(0, _MAX_CALLBACK_SCREENSHOTS)]:
        try:
            if path.is_file():
                raw = path.read_bytes()
                captures.append(
                    {
                        "FileName": path.name,
                        "Base64Content": base64.b64encode(raw).decode("ascii"),
                    }
                )
        except OSError as exc:
            print(f" [!] Failed to read violation capture '{path}': {exc}")
    return captures


def _run_analysis(
    quiz_submission_id: str,
    quiz_id: str,
    student_user_id: str,
    user_full_name: str,
    video_path: Path,
    captures_dir: Path,
) -> dict[str, Any]:
    student_info = {
        "id": student_user_id or "UNKNOWN_ID",
        "name": user_full_name or "Unknown Student",
        "exam": f"Quiz: {quiz_id}" if quiz_id else "Automated Analysis",
        "course": "N/A",
        "submission_id": quiz_submission_id,
    }

    proctor = ExamProctor()
    result = proctor.process_video(
        str(video_path),
        student_info=student_info,
        capture_dir=captures_dir,
    )

    captures = _encode_captures(result.get("captured_files", []))

    payload = {
        "QuizSubmissionId": quiz_submission_id,
        "RiskScore": float(result.get("risk_score", 0.0)),
        "SuspiciousBehavior": result.get("suspicious_behavior", "[]"),
        "DetectedObjects": result.get("detected_objects", "[]"),
        "ReportJson": result.get("report_json", "{}"),
        "ProcessedAt": result.get("processed_at", datetime.now(timezone.utc).isoformat()),
        "ViolationCaptures": captures,
    }
    gc.collect()
    return payload


def _deliver_webhook_with_retries(job: _AsyncProctorJob, payload: dict[str, Any]) -> bool:
    headers = {"Content-Type": "application/json"}
    if _API_KEY:
        headers["X-API-Key"] = _API_KEY

    max_retries = max(1, _WEBHOOK_MAX_RETRIES)
    timeout = max(15, _WEBHOOK_TIMEOUT_SECONDS)
    backoff_seconds = [5, 10, 20, 30, 60]

    for attempt in range(1, max_retries + 1):
        try:
            print(
                f" [>] [ProctorJob {job.job_id}] Delivering webhook to {job.callback_url} "
                f"(attempt {attempt}/{max_retries}, captures={len(payload.get('ViolationCaptures', []))})..."
            )
            with httpx.Client(timeout=timeout, follow_redirects=True) as client:
                resp = client.post(job.callback_url, json=payload, headers=headers)

            if 200 <= resp.status_code < 300:
                print(f" [x] [ProctorJob {job.job_id}] Webhook delivered (HTTP {resp.status_code}).")
                return True

            preview = resp.text[:300] if resp.text else ""
            print(
                f" [!] [ProctorJob {job.job_id}] Webhook attempt {attempt}/{max_retries} "
                f"returned HTTP {resp.status_code}: {preview}"
            )
            if resp.status_code not in _TRANSIENT_WEBHOOK_STATUSES:
                return False
        except Exception as exc:
            print(
                f" [!] [ProctorJob {job.job_id}] Webhook attempt {attempt}/{max_retries} "
                f"error: {type(exc).__name__}: {exc}"
            )

        if attempt < max_retries:
            time.sleep(backoff_seconds[min(attempt - 1, len(backoff_seconds) - 1)])

    return False


def _background_worker_loop() -> None:
    print(" [*] Async ProctEngine background worker thread started.")
    while True:
        job = _job_queue.get()
        if job is None:
            _job_queue.task_done()
            break

        start = time.time()
        try:
            _update_job(
                job.job_id,
                status="processing",
                startedAt=datetime.now(timezone.utc).isoformat(),
            )
            payload = _run_analysis(
                quiz_submission_id=job.quiz_submission_id,
                quiz_id=job.quiz_id,
                student_user_id=job.student_user_id,
                user_full_name=job.user_full_name,
                video_path=job.video_path,
                captures_dir=job.captures_dir,
            )
            delivered = _deliver_webhook_with_retries(job, payload)
            _update_job(
                job.job_id,
                status="completed",
                riskScore=payload["RiskScore"],
                capturesCount=len(payload.get("ViolationCaptures", [])),
                callbackDelivered=delivered,
                durationMs=int((time.time() - start) * 1000),
                completedAt=datetime.now(timezone.utc).isoformat(),
            )
        except Exception as exc:
            print(f" [!] [ProctorJob {job.job_id}] Failed: {type(exc).__name__}: {exc}")
            _update_job(
                job.job_id,
                status="failed",
                callbackDelivered=False,
                durationMs=int((time.time() - start) * 1000),
                completedAt=datetime.now(timezone.utc).isoformat(),
                error=str(exc),
            )
        finally:
            shutil.rmtree(job.temp_dir, ignore_errors=True)
            gc.collect()
            _job_queue.task_done()

    print(" [*] Async ProctEngine background worker thread stopped.")


@asynccontextmanager
async def _lifespan(_app: FastAPI):
    global _worker_thread
    _worker_thread = threading.Thread(
        target=_background_worker_loop,
        name="proctengine-async-worker",
        daemon=True,
    )
    _worker_thread.start()
    yield
    _job_queue.put(None)
    if _worker_thread and _worker_thread.is_alive():
        _worker_thread.join(timeout=5)


app = FastAPI(
    title="Greyboard ProctEngine Cheating Detection AI",
    version="1.0.0",
    description="Automated exam proctoring & cheating detection API for Greyboard LMS.",
    lifespan=_lifespan,
)


def _sanitize_filename(name: str, fallback: str = "recording.webm") -> str:
    base = Path(name or fallback).name
    cleaned = re.sub(r"[^A-Za-z0-9._-]", "_", base).strip("._")
    return cleaned or fallback


def _verify_api_key(provided_key: str | None) -> None:
    if not _API_KEY:
        return
    if not provided_key or not hmac.compare_digest(provided_key, _API_KEY):
        raise HTTPException(status_code=401, detail="Invalid or missing X-API-Key header.")


def _validate_callback_url(callback_url: str) -> str:
    parsed = urlparse(callback_url.strip())
    if parsed.scheme not in ("http", "https") or not parsed.netloc:
        raise HTTPException(status_code=400, detail="Invalid 'callbackUrl': must be a valid http(s) URL.")
    origin = f"{parsed.scheme}://{parsed.netloc}".lower()
    if _ALLOWED_CALLBACK_ORIGINS and origin not in _ALLOWED_CALLBACK_ORIGINS:
        raise HTTPException(
            status_code=403,
            detail=f"Callback origin '{origin}' is not in ALLOWED_CALLBACK_ORIGINS.",
        )
    return callback_url.strip()


async def _parse_video_upload(request: Request, temp_dir: Path) -> tuple[dict[str, Any], Path]:
    form = await request.form()
    raw_metadata = form.get("metadata")
    if not raw_metadata or not isinstance(raw_metadata, str):
        raise HTTPException(status_code=400, detail="Missing 'metadata' JSON form field.")
    try:
        metadata = json.loads(raw_metadata)
    except json.JSONDecodeError as exc:
        raise HTTPException(status_code=400, detail=f"Invalid 'metadata' JSON: {exc}")

    video_upload = form.get("video")
    if not isinstance(video_upload, UploadFile):
        raise HTTPException(status_code=400, detail="Missing 'video' file upload part.")

    safe_name = _sanitize_filename(video_upload.filename or "recording.webm")
    if not Path(safe_name).suffix:
        safe_name += ".webm"
    video_path = temp_dir / safe_name

    # Stream uploaded video to disk in 1 MB chunks to stay within Render's 512 MB RAM cap
    with open(video_path, "wb") as out_file:
        while True:
            chunk = await video_upload.read(1024 * 1024)
            if not chunk:
                break
            out_file.write(chunk)

    await video_upload.close()
    return metadata, video_path


@app.get("/")
async def root():
    return {
        "service": "Greyboard ProctEngine Cheating Detection AI",
        "status": "healthy",
        "version": "1.0.0",
        "queuedJobs": _job_queue.qsize(),
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }


@app.get("/health")
async def health():
    return {
        "status": "healthy",
        "service": "Greyboard ProctEngine Cheating Detection AI",
        "objectBackend": _detect_object_backend_hint(),
        "targetFps": float(os.getenv("PROCT_TARGET_FPS", "3.0")),
        "authEnabled": bool(_API_KEY),
        "asyncWebhookEnabled": True,
        "queuedJobs": _job_queue.qsize(),
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }


@app.post("/api/proctoring/check")
async def check_proctoring_sync(
    request: Request,
    x_api_key: str | None = Header(default=None, alias="X-API-Key"),
):
    """Synchronous video analysis fallback endpoint."""
    _verify_api_key(x_api_key)

    with tempfile.TemporaryDirectory(prefix="proct_sync_") as tmp_str:
        tmp_dir = Path(tmp_str)
        captures_dir = tmp_dir / "captures"
        captures_dir.mkdir(parents=True, exist_ok=True)
        metadata, video_path = await _parse_video_upload(request, tmp_dir)

        quiz_submission_id = str(_get_case_insensitive(metadata, "QuizSubmissionId") or "")
        quiz_id = str(_get_case_insensitive(metadata, "QuizId") or "")
        student_user_id = str(_get_case_insensitive(metadata, "StudentUserId") or "")
        user_full_name = str(_get_case_insensitive(metadata, "UserFullName") or "Unknown Student")

        if not quiz_submission_id:
            raise HTTPException(status_code=400, detail="Missing 'quizSubmissionId' in metadata.")

        payload = await asyncio.to_thread(
            _run_analysis,
            quiz_submission_id=quiz_submission_id,
            quiz_id=quiz_id,
            student_user_id=student_user_id,
            user_full_name=user_full_name,
            video_path=video_path,
            captures_dir=captures_dir,
        )

    return JSONResponse(content=payload)


@app.post("/api/proctoring/check-async", status_code=202)
async def check_proctoring_async(
    request: Request,
    x_api_key: str | None = Header(default=None, alias="X-API-Key"),
):
    """
    Asynchronous webhook endpoint: streams the uploaded quiz video to temp disk,
    queues proctoring analysis in a background worker, and immediately returns 202 Accepted.
    """
    _verify_api_key(x_api_key)

    temp_dir = Path(tempfile.mkdtemp(prefix="proct_async_"))
    captures_dir = temp_dir / "captures"
    captures_dir.mkdir(parents=True, exist_ok=True)

    try:
        metadata, video_path = await _parse_video_upload(request, temp_dir)
        quiz_submission_id = str(_get_case_insensitive(metadata, "QuizSubmissionId") or "")
        quiz_id = str(_get_case_insensitive(metadata, "QuizId") or "")
        student_user_id = str(_get_case_insensitive(metadata, "StudentUserId") or "")
        user_full_name = str(_get_case_insensitive(metadata, "UserFullName") or "Unknown Student")
        raw_callback_url = _get_case_insensitive(metadata, "CallbackUrl")

        if not quiz_submission_id:
            raise HTTPException(status_code=400, detail="Missing 'quizSubmissionId' in metadata.")
        if not raw_callback_url or not isinstance(raw_callback_url, str):
            raise HTTPException(status_code=400, detail="Missing 'callbackUrl' in metadata.")
        callback_url = _validate_callback_url(raw_callback_url)
    except Exception:
        shutil.rmtree(temp_dir, ignore_errors=True)
        raise

    job_id = str(uuid.uuid4())
    queued_at = datetime.now(timezone.utc).isoformat()
    _update_job(
        job_id,
        quizSubmissionId=quiz_submission_id,
        quizId=quiz_id,
        status="queued",
        queuedAt=queued_at,
        callbackDelivered=False,
    )

    _job_queue.put(
        _AsyncProctorJob(
            job_id=job_id,
            quiz_submission_id=quiz_submission_id,
            quiz_id=quiz_id,
            student_user_id=student_user_id,
            user_full_name=user_full_name,
            video_path=video_path,
            captures_dir=captures_dir,
            temp_dir=temp_dir,
            callback_url=callback_url,
        )
    )

    return JSONResponse(
        status_code=202,
        content={
            "jobId": job_id,
            "quizSubmissionId": quiz_submission_id,
            "status": "accepted",
            "queuedAt": queued_at,
        },
    )


@app.get("/api/proctoring/jobs/{job_id}")
async def get_job_status(
    job_id: str,
    x_api_key: str | None = Header(default=None, alias="X-API-Key"),
):
    _verify_api_key(x_api_key)
    with _jobs_lock:
        job = _jobs.get(job_id)
    if job is None:
        raise HTTPException(status_code=404, detail=f"Job '{job_id}' not found.")
    return JSONResponse(content=job)


if __name__ == "__main__":
    import uvicorn

    port = int(os.getenv("PORT", "10000"))
    uvicorn.run("api.server:app", host="0.0.0.0", port=port)
