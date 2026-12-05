from __future__ import annotations

import json
import shutil
import tempfile
import threading
import time
import traceback
import zipfile
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

import config
from core.ingestion.zip_extractor import cleanup_extractions
from core.pipeline import (
    is_code_file,
    is_zip_file,
    run_detection_pipeline,
    run_zip_detection_pipeline,
)
from core.reporting import generate_report, generate_zip_report
from core.score.file_aggregator import SubmissionAggregation, aggregate_by_submission
from core.score.fusion import Verdict

_pipeline_lock = threading.Lock()


def get_case_insensitive(d: dict, key: str, default=None):
    """Safely extracts a value from a dictionary in a case-insensitive manner."""
    if not isinstance(d, dict):
        return default
    for k, v in d.items():
        if k.lower() == key.lower():
            return v
    return default


def normalize_threshold(risk_threshold: Any) -> float:
    """Normalizes a risk threshold value into (0.0, 1.0], defaulting to 0.50 if unset or <= 0."""
    if risk_threshold is None:
        return config.DEFAULT_SUSPICIOUS_THRESHOLD
    try:
        threshold_val = float(risk_threshold)
    except (TypeError, ValueError):
        return config.DEFAULT_SUSPICIOUS_THRESHOLD

    if threshold_val <= 0.0:
        return config.DEFAULT_SUSPICIOUS_THRESHOLD
    if threshold_val > 1.0:
        threshold_val = threshold_val / 100.0
    return min(1.0, max(0.01, threshold_val))


def make_failed_response(
    assignment_id: str | None,
    total_submissions: int,
    err_msg: str,
    start_time: float,
) -> dict[str, Any]:
    print(f" [!] Returning failed response. Reason: {err_msg}")
    return {
        "AssignmentId": str(assignment_id) if assignment_id else None,
        "Status": "failed",
        "Error": err_msg,
        "ProcessedAt": datetime.now(timezone.utc).isoformat(),
        "DurationMs": int((time.time() - start_time) * 1000),
        "Summary": {
            "TotalSubmissions": total_submissions,
            "TotalPairsAnalyzed": 0,
            "SuspiciousPairsCount": 0,
            "ClearPairsCount": 0,
            "HighestScore": 0.0,
            "AverageScore": 0.0,
        },
        "Submissions": [],
    }


def _run_detection_batch(
    files_map: dict[str, str], is_code: bool, lang_code: str = "en"
) -> tuple[list, list, dict]:
    """Runs either the code or text plagiarism pipeline on a batch of single files."""
    print(
        f" [>] _run_detection_batch called with {len(files_map)} file(s), "
        f"is_code={is_code}, lang_code={lang_code}"
    )

    if len(files_map) < 2:
        print(f" [!] Skipping detection — need at least 2 files, got {len(files_map)}")
        return [], [], {}

    file_paths = [Path(path) for path in files_map.values()]
    verdicts, features = run_detection_pipeline(
        file_paths=file_paths,
        is_code=is_code,
        lang_code=lang_code,
        min_verdict=Verdict.CLEAR,
    )
    print(f" [>] Pipeline returned {len(verdicts)} verdict(s) and {len(features)} feature set(s)")

    id_by_path = {str(Path(path).resolve()): sub_id for sub_id, path in files_map.items()}
    feat_id_by_path = {}
    for f in features:
        resolved = str(Path(f.file_path).resolve())
        if resolved in id_by_path:
            feat_id_by_path[resolved] = id_by_path[resolved]

    return verdicts, features, feat_id_by_path


def _process_single_file_submissions(
    files_map: dict[str, str],
    submission_ids: list[str],
    assignment_id: str | None,
    language: str,
) -> tuple[list[dict[str, Any]], list]:
    """Process single-file submissions using the code or text pipeline."""
    is_code = False
    if files_map:
        code_count = sum(1 for p in files_map.values() if is_code_file(p))
        is_code = code_count > 0 and code_count >= (len(files_map) / 2)
        print(
            f" [>] Category detection across {len(files_map)} file(s): "
            f"code_files={code_count}, is_code={is_code}"
        )

    verdicts, _, feat_id_by_path = _run_detection_batch(
        files_map=files_map,
        is_code=is_code,
        lang_code=language,
    )

    responses: list[dict[str, Any]] = []
    for sub_id in submission_ids:
        report = generate_report(
            verdicts=verdicts,
            assignment_id=str(assignment_id) if assignment_id else "",
            submission_id=sub_id,
            is_code=is_code,
            id_lookup=feat_id_by_path,
            metadata={"assignmentId": str(assignment_id) if assignment_id else None},
        )

        responses.append(
            {
                "AssignmentSubmissionId": sub_id,
                "Confidence": float(report.get("confidence", 0.0)),
                "Category": "Code" if is_code else "Text",
                "RiskScore": float(report.get("riskScore", 0.0)),
                "ReportJson": json.dumps(report),
                "IsCheated": bool(report.get("isCheated", False)),
            }
        )

    return responses, verdicts


def _bundle_files_as_zip(sub_id: str, files: list[Path], bundle_dir: Path) -> Path:
    """Packs one or more plain files for a submission into a temporary ZIP archive."""
    zip_path = bundle_dir / f"{sub_id}.zip"
    used_names: set[str] = set()
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for file_path in files:
            arcname = file_path.name
            if arcname in used_names:
                stem = file_path.stem
                suffix = file_path.suffix
                idx = 1
                while f"{stem}_{idx}{suffix}" in used_names:
                    idx += 1
                arcname = f"{stem}_{idx}{suffix}"
            used_names.add(arcname)
            zf.write(file_path, arcname=arcname)
    return zip_path


def _process_archive_or_multi_file_submissions(
    submissions_files: dict[str, list[Path]],
    submission_ids: list[str],
    assignment_id: str | None,
    language: str,
) -> tuple[list[dict[str, Any]], list]:
    """Process ZIP/RAR or multi-file submissions with per-file granularity."""
    print(
        f" [x] Archive/multi-file submissions detected. "
        f"Running ZIP pipeline on {len(submissions_files)} submission(s)..."
    )

    with tempfile.TemporaryDirectory(prefix="plag_zip_work_") as temp_work_str:
        temp_work = Path(temp_work_str)
        bundle_dir = temp_work / "bundles"
        extract_work_dir = temp_work / "extracted"
        bundle_dir.mkdir(parents=True, exist_ok=True)
        extract_work_dir.mkdir(parents=True, exist_ok=True)

        zip_paths: dict[str, Path] = {}
        for sub_id, paths in submissions_files.items():
            valid_paths = [p for p in paths if p.exists() and p.is_file()]
            if not valid_paths:
                continue
            if len(valid_paths) == 1 and is_zip_file(valid_paths[0]):
                zip_paths[sub_id] = valid_paths[0]
            else:
                non_archive = [p for p in valid_paths if not is_zip_file(p)]
                archives = [p for p in valid_paths if is_zip_file(p)]
                if archives and not non_archive:
                    zip_paths[sub_id] = archives[0]
                elif non_archive:
                    zip_paths[sub_id] = _bundle_files_as_zip(sub_id, non_archive, bundle_dir)

        if not zip_paths:
            print(" [!] No valid files found for archive pipeline.")
            aggregations: dict[str, SubmissionAggregation] = {}
            all_verdicts = []
        else:
            zip_result = run_zip_detection_pipeline(
                zip_paths=zip_paths,
                lang_code=language,
                min_verdict=Verdict.CLEAR,
                work_dir=extract_work_dir,
            )
            all_verdicts = zip_result.code_verdicts + zip_result.text_verdicts
            aggregations = aggregate_by_submission(
                code_verdicts=zip_result.code_verdicts,
                text_verdicts=zip_result.text_verdicts,
                file_origins=zip_result.file_origins,
            )
            cleanup_extractions(zip_result.inventories)

        responses: list[dict[str, Any]] = []
        for sub_id in submission_ids:
            aggregation = aggregations.get(sub_id)
            if aggregation is None:
                aggregation = SubmissionAggregation(
                    submission_id=sub_id,
                    overall_score=0.0,
                    is_cheated=False,
                )

            report = generate_zip_report(
                aggregation=aggregation,
                assignment_id=str(assignment_id) if assignment_id else "",
                metadata={"assignmentId": str(assignment_id) if assignment_id else None},
            )

            responses.append(
                {
                    "AssignmentSubmissionId": sub_id,
                    "Confidence": float(report.get("confidence", 0.0)),
                    "Category": report.get("category", "Mixed"),
                    "RiskScore": float(report.get("riskScore", 0.0)),
                    "ReportJson": json.dumps(report),
                    "IsCheated": bool(aggregation.is_cheated),
                    "FlaggedFiles": aggregation.flagged_file_names,
                    "TotalFilesAnalyzed": aggregation.total_files_analyzed,
                }
            )

        return responses, all_verdicts


def run_plagiarism_check(
    assignment_id: str | None,
    submissions_files: dict[str, list[Path]],
    submission_ids: list[str] | None = None,
    risk_threshold: Any = None,
    language: str = "en",
) -> dict[str, Any]:
    """
    Thread-safe plagiarism detection entry point shared by the HTTP API and RabbitMQ worker.
    Returns a dictionary matching Greyboard's PlagiarismResultMessage schema.
    """
    start_time = time.time()
    ordered_ids = submission_ids if submission_ids is not None else list(submissions_files.keys())
    lang = (language or config.DEFAULT_LANG).strip().lower()
    if lang not in config.SPACY_MODELS:
        lang = config.DEFAULT_LANG

    threshold_val = normalize_threshold(risk_threshold)

    try:
        with _pipeline_lock:
            previous_threshold = config.SUSPICIOUS_THRESHOLD
            config.SUSPICIOUS_THRESHOLD = threshold_val
            try:
                has_archive_or_multi = any(
                    len(paths) > 1 or any(is_zip_file(p) for p in paths)
                    for paths in submissions_files.values()
                )

                if has_archive_or_multi:
                    responses, verdicts = _process_archive_or_multi_file_submissions(
                        submissions_files=submissions_files,
                        submission_ids=ordered_ids,
                        assignment_id=assignment_id,
                        language=lang,
                    )
                else:
                    single_map = {
                        sub_id: str(paths[0].resolve())
                        for sub_id, paths in submissions_files.items()
                        if paths and paths[0].exists()
                    }
                    responses, verdicts = _process_single_file_submissions(
                        files_map=single_map,
                        submission_ids=ordered_ids,
                        assignment_id=assignment_id,
                        language=lang,
                    )

                highest_score = max((v.composite_score for v in verdicts), default=0.0)
                avg_score = (
                    sum(v.composite_score for v in verdicts) / len(verdicts)
                    if verdicts
                    else 0.0
                )
                suspicious_count = sum(1 for v in verdicts if v.verdict == Verdict.SUSPICIOUS)
                clear_count = len(verdicts) - suspicious_count
            finally:
                config.SUSPICIOUS_THRESHOLD = previous_threshold

        duration_ms = int((time.time() - start_time) * 1000)
        print(
            f" [x] run_plagiarism_check completed in {duration_ms}ms. "
            f"Suspicious={suspicious_count}, Clear={clear_count}, "
            f"HighestScore={highest_score:.4f}, AvgScore={avg_score:.4f}"
        )

        return {
            "AssignmentId": str(assignment_id) if assignment_id else None,
            "Status": "completed",
            "Error": None,
            "ProcessedAt": datetime.now(timezone.utc).isoformat(),
            "DurationMs": duration_ms,
            "Summary": {
                "TotalSubmissions": len(ordered_ids),
                "TotalPairsAnalyzed": len(verdicts),
                "SuspiciousPairsCount": suspicious_count,
                "ClearPairsCount": clear_count,
                "HighestScore": float(highest_score),
                "AverageScore": float(avg_score),
            },
            "Submissions": responses,
        }
    except Exception as e:
        print(f" [!] UNHANDLED EXCEPTION in run_plagiarism_check: {type(e).__name__}: {e}")
        print(f" [!] Full traceback:\n{traceback.format_exc()}")
        return make_failed_response(assignment_id, len(ordered_ids), str(e), start_time)


def resolve_local_path(raw_path: str, base: Path | None) -> Path:
    """
    Resolves a backend submission path against SUBMISSIONS_BASE_PATH.
    Handles leading '/uploads/' prefix transparently when SUBMISSIONS_BASE_PATH
    already points to the uploads root directory.
    """
    sanitized = raw_path.replace("\\", "/").lstrip("/")

    if base is None:
        return Path(raw_path)

    candidate = base / sanitized
    if candidate.exists():
        return candidate

    if sanitized.lower().startswith("uploads/"):
        stripped = sanitized[len("uploads/"):]
        alt = base / stripped
        if alt.exists():
            return alt

    if sanitized.lower().startswith("wwwroot/uploads/"):
        stripped = sanitized[len("wwwroot/uploads/"):]
        alt = base / stripped
        if alt.exists():
            return alt

    return candidate


def resolve_submission_files_from_message(
    submission_objects: list[dict[str, Any]],
) -> tuple[dict[str, list[Path]], list[str], list[Path]]:
    """Resolves local filesystem paths from RabbitMQ PlagiarismCheckMessage submission objects."""
    base = Path(config.SUBMISSIONS_BASE_PATH) if config.SUBMISSIONS_BASE_PATH else None
    print(f" [>] SUBMISSIONS_BASE_PATH: {base} (exists={base.exists() if base else 'N/A'})")

    submissions_files: dict[str, list[Path]] = {}
    submission_ids: list[str] = []
    temp_files: list[Path] = []

    for idx, obj in enumerate(submission_objects):
        sub_id_raw = get_case_insensitive(obj, "SubmissionId")
        if not sub_id_raw:
            print(f" [!] Submission [{idx}]: Skipping — missing SubmissionId")
            continue

        sub_id = str(sub_id_raw)
        submission_ids.append(sub_id)
        file_ext = get_case_insensitive(obj, "FileExtension", "") or ""
        raw_paths = get_case_insensitive(obj, "FilePaths") or []
        single_path = get_case_insensitive(obj, "Path")

        candidate_raw_paths: list[str] = []
        if isinstance(raw_paths, list) and raw_paths:
            candidate_raw_paths.extend([str(p) for p in raw_paths if p])
        elif single_path:
            candidate_raw_paths.append(str(single_path))

        resolved_list: list[Path] = []
        for raw_path in candidate_raw_paths:
            p = resolve_local_path(raw_path, base)
            print(f" [>] Submission {sub_id}: resolved '{raw_path}' -> {p} (exists={p.exists()})")
            if not p.exists():
                print(f" [!]   Warning: Path does not exist: {p}")
                continue

            if p.is_dir():
                children = sorted([f for f in p.iterdir() if f.is_file()])
                print(f" [>]   Path is a directory with {len(children)} file(s)")
                resolved_list.extend(children)
            else:
                resolved_list.append(p)

        final_files: list[Path] = []
        for f in resolved_list:
            if not f.suffix and file_ext:
                ext = file_ext if file_ext.startswith(".") else f".{file_ext}"
                new_p = f.with_suffix(ext)
                shutil.copy2(str(f), str(new_p))
                temp_files.append(new_p)
                final_files.append(new_p.resolve())
            else:
                final_files.append(f.resolve())

        if final_files:
            submissions_files[sub_id] = final_files

    return submissions_files, submission_ids, temp_files
