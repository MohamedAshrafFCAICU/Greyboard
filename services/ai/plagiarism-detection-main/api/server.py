from __future__ import annotations

import asyncio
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

project_root = str(Path(__file__).resolve().parent.parent)
if project_root not in sys.path:
    sys.path.insert(0, project_root)

import config
from core.features.embedding_backend import get_active_provider
from core.service import get_case_insensitive, run_plagiarism_check

_MAX_TRACKED_JOBS = 200
_TRANSIENT_WEBHOOK_STATUSES = {408, 425, 429, 500, 502, 503, 504}


@dataclass
class _AsyncPlagiarismJob:
    job_id: str
    assignment_id: str | None
    submissions_files: dict[str, list[Path]]
    submission_ids: list[str]
    risk_threshold: Any
    language: str
    callback_url: str
    temp_dir: Path


_job_queue: queue.Queue[_AsyncPlagiarismJob | None] = queue.Queue()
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


def _deliver_webhook_with_retries(job: _AsyncPlagiarismJob, payload: dict[str, Any]) -> bool:
    headers = {"Content-Type": "application/json"}
    if config.PLAGIARISM_API_KEY:
        headers["X-API-Key"] = config.PLAGIARISM_API_KEY

    max_retries = max(1, config.WEBHOOK_MAX_RETRIES)
    timeout = max(10, config.WEBHOOK_TIMEOUT_SECONDS)
    backoff_seconds = [5, 10, 20, 30, 60]

    for attempt in range(1, max_retries + 1):
        try:
            print(
                f" [>] [Job {job.job_id}] Delivering webhook callback to {job.callback_url} "
                f"(attempt {attempt}/{max_retries})..."
            )
            with httpx.Client(timeout=timeout, follow_redirects=True) as client:
                resp = client.post(job.callback_url, json=payload, headers=headers)

            if 200 <= resp.status_code < 300:
                print(
                    f" [x] [Job {job.job_id}] Webhook delivered successfully "
                    f"(HTTP {resp.status_code})."
                )
                return True

            body_preview = resp.text[:300] if resp.text else ""
            print(
                f" [!] [Job {job.job_id}] Webhook attempt {attempt}/{max_retries} returned "
                f"HTTP {resp.status_code}: {body_preview}"
            )

            if resp.status_code not in _TRANSIENT_WEBHOOK_STATUSES:
                return False
        except Exception as exc:
            print(
                f" [!] [Job {job.job_id}] Webhook attempt {attempt}/{max_retries} error: "
                f"{type(exc).__name__}: {exc}"
            )

        if attempt < max_retries:
            delay = backoff_seconds[min(attempt - 1, len(backoff_seconds) - 1)]
            time.sleep(delay)

    return False


def _background_worker_loop() -> None:
    print(" [*] Async plagiarism background worker thread started.")
    while True:
        job = _job_queue.get()
        if job is None:
            _job_queue.task_done()
            break

        try:
            _update_job(
                job.job_id,
                status="processing",
                startedAt=datetime.now(timezone.utc).isoformat(),
            )
            result = run_plagiarism_check(
                assignment_id=job.assignment_id,
                submissions_files=job.submissions_files,
                submission_ids=job.submission_ids,
                risk_threshold=job.risk_threshold,
                language=job.language,
            )

            delivered = _deliver_webhook_with_retries(job, result)
            _update_job(
                job.job_id,
                status=result.get("Status", "completed"),
                callbackDelivered=delivered,
                completedAt=datetime.now(timezone.utc).isoformat(),
                durationMs=result.get("DurationMs"),
                error=result.get("Error"),
            )
        except Exception as exc:
            print(f" [!] [Job {job.job_id}] Unhandled worker error: {type(exc).__name__}: {exc}")
            _update_job(
                job.job_id,
                status="failed",
                callbackDelivered=False,
                completedAt=datetime.now(timezone.utc).isoformat(),
                error=str(exc),
            )
        finally:
            shutil.rmtree(job.temp_dir, ignore_errors=True)
            _job_queue.task_done()

    print(" [*] Async plagiarism background worker thread stopped.")


@asynccontextmanager
async def _lifespan(_app: FastAPI):
    global _worker_thread
    _worker_thread = threading.Thread(
        target=_background_worker_loop,
        name="plagiarism-async-worker",
        daemon=True,
    )
    _worker_thread.start()
    yield
    _job_queue.put(None)
    if _worker_thread and _worker_thread.is_alive():
        _worker_thread.join(timeout=5)


app = FastAPI(
    title="Greyboard Plagiarism Detection AI",
    version="3.1.0",
    description="Multi-strategy text, code, and archive plagiarism detection API for Greyboard LMS.",
    lifespan=_lifespan,
)


def _sanitize_filename(name: str, fallback: str = "submission.txt") -> str:
    base = Path(name or fallback).name
    cleaned = re.sub(r"[^A-Za-z0-9._-]", "_", base).strip("._")
    return cleaned or fallback


def _verify_api_key(provided_key: str | None) -> None:
    expected = config.PLAGIARISM_API_KEY
    if not expected:
        return
    if not provided_key or not hmac.compare_digest(provided_key, expected):
        raise HTTPException(status_code=401, detail="Invalid or missing X-API-Key header.")


def _validate_callback_url(callback_url: str) -> str:
    parsed = urlparse(callback_url.strip())
    if parsed.scheme not in ("http", "https") or not parsed.netloc:
        raise HTTPException(
            status_code=400,
            detail="Invalid 'callbackUrl': must be a valid http(s) URL.",
        )

    origin = f"{parsed.scheme}://{parsed.netloc}".lower()
    if config.ALLOWED_CALLBACK_ORIGINS and origin not in config.ALLOWED_CALLBACK_ORIGINS:
        raise HTTPException(
            status_code=403,
            detail=f"Callback origin '{origin}' is not in ALLOWED_CALLBACK_ORIGINS.",
        )
    return callback_url.strip()


async def _parse_multipart_submissions(
    request: Request,
    temp_dir: Path,
) -> tuple[dict[str, Any], dict[str, list[Path]], list[str]]:
    form = await request.form()
    raw_metadata = form.get("metadata")
    if not raw_metadata or not isinstance(raw_metadata, str):
        raise HTTPException(status_code=400, detail="Missing 'metadata' JSON form field.")

    try:
        metadata = json.loads(raw_metadata)
    except json.JSONDecodeError as exc:
        raise HTTPException(status_code=400, detail=f"Invalid 'metadata' JSON: {exc}")

    submissions_meta = get_case_insensitive(metadata, "Submissions", []) or []
    if not isinstance(submissions_meta, list) or len(submissions_meta) == 0:
        raise HTTPException(status_code=400, detail="Metadata must include at least one submission.")

    submissions_files: dict[str, list[Path]] = {}
    submission_ids: list[str] = []

    for idx, sub_meta in enumerate(submissions_meta):
        sub_id_raw = get_case_insensitive(sub_meta, "SubmissionId")
        if not sub_id_raw:
            continue
        sub_id = str(sub_id_raw)
        submission_ids.append(sub_id)
        fallback_ext = get_case_insensitive(sub_meta, "FileExtension", "") or ""

        sub_dir = temp_dir / f"{idx}_{_sanitize_filename(sub_id, f'sub_{idx}')}"
        sub_dir.mkdir(parents=True, exist_ok=True)

        files_spec = get_case_insensitive(sub_meta, "Files", []) or []
        saved_paths: list[Path] = []

        for f_idx, file_entry in enumerate(files_spec):
            field_name = get_case_insensitive(file_entry, "FieldName")
            declared_name = get_case_insensitive(file_entry, "FileName") or f"file_{f_idx}"
            if not field_name:
                continue

            upload = form.get(field_name)
            if not isinstance(upload, UploadFile):
                print(f" [!] Form part '{field_name}' missing for submission {sub_id}")
                continue

            safe_name = _sanitize_filename(declared_name or upload.filename or f"file_{f_idx}")
            if not Path(safe_name).suffix and fallback_ext:
                ext = fallback_ext if fallback_ext.startswith(".") else f".{fallback_ext}"
                safe_name = f"{safe_name}{ext}"

            dest_path = sub_dir / safe_name
            if dest_path.exists():
                dest_path = sub_dir / f"{f_idx}_{safe_name}"

            content = await upload.read()
            dest_path.write_bytes(content)
            saved_paths.append(dest_path)

        if saved_paths:
            submissions_files[sub_id] = saved_paths

    return metadata, submissions_files, submission_ids


@app.get("/")
async def root():
    return {
        "service": "Greyboard Plagiarism Detection AI",
        "status": "healthy",
        "version": "3.1.0",
        "queuedJobs": _job_queue.qsize(),
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }


@app.get("/health")
async def health():
    return {
        "status": "healthy",
        "service": "Greyboard Plagiarism Detection AI",
        "embeddingProvider": get_active_provider(),
        "textModel": config.HF_INFERENCE_MODEL if get_active_provider() == "hf_inference" else config.DEFAULT_MODEL,
        "codeModel": config.HF_INFERENCE_MODEL if get_active_provider() == "hf_inference" else config.DEFAULT_CODE_MODEL,
        "defaultThreshold": config.DEFAULT_SUSPICIOUS_THRESHOLD,
        "authEnabled": bool(config.PLAGIARISM_API_KEY),
        "asyncWebhookEnabled": True,
        "queuedJobs": _job_queue.qsize(),
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }


@app.post("/api/plagiarism/check")
async def check_plagiarism(
    request: Request,
    x_api_key: str | None = Header(default=None, alias="X-API-Key"),
):
    """
    Synchronous HTTP endpoint: runs the detection pipeline and returns the PlagiarismResultMessage JSON directly.
    """
    _verify_api_key(x_api_key)

    with tempfile.TemporaryDirectory(prefix="greyboard_plag_req_") as temp_dir_str:
        metadata, submissions_files, submission_ids = await _parse_multipart_submissions(
            request, Path(temp_dir_str)
        )
        assignment_id = get_case_insensitive(metadata, "AssignmentId")
        options = get_case_insensitive(metadata, "Options", {}) or {}
        risk_threshold = get_case_insensitive(options, "RiskThreshold")
        language = get_case_insensitive(options, "Language") or "en"

        result = await asyncio.to_thread(
            run_plagiarism_check,
            assignment_id=str(assignment_id) if assignment_id else None,
            submissions_files=submissions_files,
            submission_ids=submission_ids,
            risk_threshold=risk_threshold,
            language=language,
        )

    return JSONResponse(content=result)


@app.post("/api/plagiarism/check-async", status_code=202)
async def check_plagiarism_async(
    request: Request,
    x_api_key: str | None = Header(default=None, alias="X-API-Key"),
):
    """
    Asynchronous webhook endpoint: accepts submission files + callbackUrl, queues ML inference
    in a background worker, and immediately returns 202 Accepted. When processing completes,
    posts PlagiarismResultMessage to callbackUrl with retries and X-API-Key authentication.
    """
    _verify_api_key(x_api_key)

    temp_dir = Path(tempfile.mkdtemp(prefix="greyboard_plag_async_"))
    try:
        metadata, submissions_files, submission_ids = await _parse_multipart_submissions(
            request, temp_dir
        )
        assignment_id = get_case_insensitive(metadata, "AssignmentId")
        options = get_case_insensitive(metadata, "Options", {}) or {}
        risk_threshold = get_case_insensitive(options, "RiskThreshold")
        language = get_case_insensitive(options, "Language") or "en"
        raw_callback_url = get_case_insensitive(metadata, "CallbackUrl")

        if not raw_callback_url or not isinstance(raw_callback_url, str):
            raise HTTPException(
                status_code=400,
                detail="Missing 'callbackUrl' in metadata for async webhook mode.",
            )
        callback_url = _validate_callback_url(raw_callback_url)
    except Exception:
        shutil.rmtree(temp_dir, ignore_errors=True)
        raise

    job_id = str(uuid.uuid4())
    queued_at = datetime.now(timezone.utc).isoformat()
    _update_job(
        job_id,
        assignmentId=str(assignment_id) if assignment_id else None,
        status="queued",
        queuedAt=queued_at,
        callbackDelivered=False,
        totalSubmissions=len(submission_ids),
    )

    _job_queue.put(
        _AsyncPlagiarismJob(
            job_id=job_id,
            assignment_id=str(assignment_id) if assignment_id else None,
            submissions_files=submissions_files,
            submission_ids=submission_ids,
            risk_threshold=risk_threshold,
            language=language,
            callback_url=callback_url,
            temp_dir=temp_dir,
        )
    )

    return JSONResponse(
        status_code=202,
        content={
            "jobId": job_id,
            "assignmentId": str(assignment_id) if assignment_id else None,
            "status": "accepted",
            "queuedAt": queued_at,
        },
    )


@app.get("/api/plagiarism/jobs/{job_id}")
async def get_job_status(
    job_id: str,
    x_api_key: str | None = Header(default=None, alias="X-API-Key"),
):
    """Returns the tracked status of an async plagiarism job."""
    _verify_api_key(x_api_key)
    with _jobs_lock:
        job = _jobs.get(job_id)
    if job is None:
        raise HTTPException(status_code=404, detail=f"Job '{job_id}' not found.")
    return JSONResponse(content=job)


if __name__ == "__main__":
    import uvicorn

    port = int(os.getenv("PORT", "7860"))
    uvicorn.run("api.server:app", host="0.0.0.0", port=port)
