import sys
import json
import pika
import time
import shutil
import traceback
from pathlib import Path
from datetime import datetime, timezone

project_root = str(Path(__file__).resolve().parent.parent)
if project_root not in sys.path:
    sys.path.insert(0, project_root)

import config
from core.score.fusion import Verdict
from core.reporting import generate_report, generate_zip_report
from core.pipeline import run_detection_pipeline, is_code_file, is_zip_file, run_zip_detection_pipeline
from core.score.file_aggregator import aggregate_by_submission
from core.ingestion.zip_extractor import cleanup_extractions


def get_case_insensitive(d: dict, key: str, default=None):
    """Safely extracts a value from a dictionary in a case-insensitive manner."""
    if not isinstance(d, dict):
        return default
    for k, v in d.items():
        if k.lower() == key.lower():
            return v
    return default


def run_detection_batch(files_map: dict[str, str], is_code: bool, lang_code: str = "en") -> tuple[list, list, dict]:
    """
    Runs either the code or text plagiarism pipeline on a batch of files.
    files_map: submission_id -> local_file_path

    Returns:
        (verdicts, features, feat_id_by_path)
    """
    print(f" [>] run_detection_batch called with {len(files_map)} file(s), is_code={is_code}, lang_code={lang_code}")

    if len(files_map) < 2:
        print(f" [!] Skipping detection — need at least 2 files, got {len(files_map)}")
        return [], [], {}

    file_paths = [Path(path) for path in files_map.values()]
    print(f" [>] File paths passed to pipeline:")
    for fp in file_paths:
        print(f"       - {fp}  (exists={fp.exists()}, size={fp.stat().st_size if fp.exists() else 'N/A'} bytes)")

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
        else:
            print(f" [!] Feature path not found in id_by_path map: {resolved}")

    print(f" [>] feat_id_by_path resolved for {len(feat_id_by_path)} feature(s)")
    return verdicts, features, feat_id_by_path


def _process_single_file_submissions(
    files_map: dict[str, str],
    submission_objects: list[dict],
    assignment_id,
    language: str,
) -> tuple[list[dict], list]:
    """
    Process single-file submissions using the existing pipeline.
    Returns (responses, verdicts).
    """
    is_code = False
    if files_map:
        first_path = list(files_map.values())[0]
        is_code = is_code_file(first_path)
        print(f" [>] Category detection on first file '{Path(first_path).name}': is_code={is_code}")
    else:
        print(f" [!] files_map is empty — no files to analyze. All verdicts will be empty.")

    print(f" [x] Running batch detection on {len(files_map)} files "
          f"(Category: {'Code' if is_code else 'Text'}, Language: {language})...")

    verdicts, features, feat_id_by_path = run_detection_batch(
        files_map=files_map,
        is_code=is_code,
        lang_code=language
    )

    print(f" [>] Detection complete. Verdicts: {len(verdicts)}, Features: {len(features)}")
    for v in verdicts:
        print(f"       Pair verdict: score={v.composite_score:.4f}, verdict={v.verdict}")

    responses = []
    for obj in submission_objects:
        sub_id = str(get_case_insensitive(obj, "SubmissionId"))
        print(f" [>] Generating report for submission {sub_id}...")

        report = generate_report(
            verdicts=verdicts,
            assignment_id=str(assignment_id) if assignment_id else "",
            submission_id=sub_id,
            is_code=is_code,
            id_lookup=feat_id_by_path,
            metadata={
                "assignmentId": str(assignment_id) if assignment_id else None
            }
        )

        confidence = report.get("confidence", 0.0)
        risk_score = report.get("riskScore", 0.0)
        is_cheated = report.get("isCheated", False)
        print(f" [>]   confidence={confidence:.4f}, riskScore={risk_score:.4f}, isCheated={is_cheated}")

        response_dto = {
            "AssignmentSubmissionId": sub_id,
            "Confidence": float(confidence),
            "Category": "Code" if is_code else "Text",
            "RiskScore": float(risk_score),
            "ReportJson": json.dumps(report),
            "IsCheated": bool(is_cheated)
        }
        responses.append(response_dto)

    return responses, verdicts


def _process_zip_submissions(files_map: dict[str, str], assignment_id, language: str) -> tuple[list[dict], list]:
    """
    Process ZIP archive submissions with per-file granularity.
    Returns (responses, all_verdicts).
    """
    print(f" [x] ZIP submissions detected. Running ZIP pipeline on {len(files_map)} submission(s)...")

    zip_paths: dict[str, Path] = {}
    for sub_id, file_path in files_map.items():
        p = Path(file_path)
        if is_zip_file(p):
            zip_paths[sub_id] = p
        else:
            print(f" [!] Submission {sub_id}: '{p.name}' is not a ZIP file, skipping in ZIP pipeline")

    if not zip_paths:
        print(f" [!] No valid ZIP files found. Returning empty results.")
        return [], []

    zip_result = run_zip_detection_pipeline(
        zip_paths=zip_paths,
        lang_code=language,
        min_verdict=Verdict.CLEAR,
    )

    all_verdicts = zip_result.code_verdicts + zip_result.text_verdicts
    print(f" [>] ZIP pipeline complete. "
          f"Code verdicts: {len(zip_result.code_verdicts)}, "
          f"Text verdicts: {len(zip_result.text_verdicts)}")

    aggregations = aggregate_by_submission(
        code_verdicts=zip_result.code_verdicts,
        text_verdicts=zip_result.text_verdicts,
        file_origins=zip_result.file_origins,
    )

    responses = []
    for sub_id, aggregation in aggregations.items():
        print(f" [>] Generating ZIP report for submission {sub_id}...")
        print(f" [>]   overall_score={aggregation.overall_score:.4f}, "
              f"is_cheated={aggregation.is_cheated}, "
              f"flagged_files={aggregation.flagged_file_names}")

        report = generate_zip_report(
            aggregation=aggregation,
            assignment_id=str(assignment_id) if assignment_id else "",
            metadata={
                "assignmentId": str(assignment_id) if assignment_id else None
            }
        )

        response_dto = {
            "AssignmentSubmissionId": sub_id,
            "Confidence": float(report.get("confidence", 0.0)),
            "Category": report.get("category", "Mixed"),
            "RiskScore": float(report.get("riskScore", 0.0)),
            "ReportJson": json.dumps(report),
            "IsCheated": bool(aggregation.is_cheated),
            "FlaggedFiles": aggregation.flagged_file_names,
            "TotalFilesAnalyzed": aggregation.total_files_analyzed,
        }
        responses.append(response_dto)

    cleanup_extractions(zip_result.inventories)

    return responses, all_verdicts


def process_message(body: bytes) -> dict:
    """Parses PlagiarismCheckMessage body, runs batch detection, and generates report responses."""
    start_time = time.time()
    print(f" [>] process_message started at {datetime.now(timezone.utc).isoformat()}")

    try:
        data = json.loads(body.decode('utf-8'))
        print(f" [>] Message parsed successfully. Top-level keys: {list(data.keys())}")
    except Exception as e:
        print(f" [!] FATAL: Failed to parse message body as JSON: {e}")
        print(f"     Raw body (first 500 chars): {body[:500]}")
        raise

    assignment_id = get_case_insensitive(data, "AssignmentId")
    submission_objects = get_case_insensitive(data, "SubmissionObjects", [])
    options = get_case_insensitive(data, "Options", {})
    risk_threshold = get_case_insensitive(options, "RiskThreshold")
    language = get_case_insensitive(options, "Language") or "en"

    print(f" [>] AssignmentId     : {assignment_id}")
    print(f" [>] SubmissionObjects: {len(submission_objects)} item(s)")
    print(f" [>] RiskThreshold    : {risk_threshold}")
    print(f" [>] Language         : {language}")

    def make_failed_response(err_msg):
        print(f" [!] Returning failed response. Reason: {err_msg}")
        return {
            "AssignmentId": str(assignment_id) if assignment_id else None,
            "Status": "failed",
            "Error": err_msg,
            "ProcessedAt": datetime.now(timezone.utc).isoformat(),
            "DurationMs": int((time.time() - start_time) * 1000),
            "Summary": {
                "TotalSubmissions": len(submission_objects),
                "TotalPairsAnalyzed": 0,
                "SuspiciousPairsCount": 0,
                "ClearPairsCount": 0,
                "HighestScore": 0.0,
                "AverageScore": 0.0
            },
            "Submissions": []
        }

    try:
        if risk_threshold is not None:
            try:
                threshold_val = float(risk_threshold)
                if threshold_val > 1.0:
                    print(f" [>] RiskThreshold {threshold_val} > 1.0, normalizing to {threshold_val / 100.0}")
                    threshold_val = threshold_val / 100.0
                config.SUSPICIOUS_THRESHOLD = threshold_val
                print(f" [x] Set dynamic risk threshold to {threshold_val}")
            except Exception as e:
                print(f" [!] Error parsing RiskThreshold '{risk_threshold}': {e}")
        else:
            print(f" [>] No RiskThreshold provided, using default: {getattr(config, 'SUSPICIOUS_THRESHOLD', 'N/A')}")

        base = Path(config.SUBMISSIONS_BASE_PATH) if config.SUBMISSIONS_BASE_PATH else None
        print(f" [>] SUBMISSIONS_BASE_PATH: {base}  (exists={base.exists() if base else 'N/A'})")

        files_map = {}
        temp_files = []

        for idx, obj in enumerate(submission_objects):
            sub_id = get_case_insensitive(obj, "SubmissionId")
            path = get_case_insensitive(obj, "Path")
            file_ext = get_case_insensitive(obj, "FileExtension", "")
            print(f" [>] Submission [{idx}]: id={sub_id}, path={path}, ext='{file_ext}'")

            if not sub_id:
                print(f" [!]   Skipping — missing SubmissionId")
                continue
            if not path:
                print(f" [!]   Skipping — missing Path")
                continue

            sanitized = path.lstrip("/\\")
            p = base / sanitized if base else Path(path)
            print(f" [>]   Resolved path: {p}  (exists={p.exists()})")

            if not p.exists():
                print(f" [!]   Warning: Path does not exist: {p}")
                continue

            if p.is_dir():
                children = [f for f in p.iterdir() if f.is_file()]
                print(f" [>]   Path is a directory with {len(children)} file(s)")
                if children:
                    p = children[0]
                    print(f" [i]   Resolved directory to first file: {p.name}")
                else:
                    print(f" [!]   Warning: Directory is empty: {p}")
                    continue

            if not p.suffix and file_ext:
                ext = file_ext if file_ext.startswith(".") else f".{file_ext}"
                new_p = p.with_suffix(ext)
                print(f" [>]   File has no extension, copying to: {new_p}")
                shutil.copy2(str(p), str(new_p))
                temp_files.append(new_p)
                files_map[str(sub_id)] = str(new_p.resolve())
            else:
                files_map[str(sub_id)] = str(p.resolve())

            print(f" [>]   Mapped submission {sub_id} -> {files_map[str(sub_id)]}")

        print(f" [>] File resolution complete. {len(files_map)}/{len(submission_objects)} submission(s) resolved.")
        if len(files_map) < len(submission_objects):
            print(f" [!] {len(submission_objects) - len(files_map)} submission(s) were skipped due to missing or invalid paths.")
            
        has_zip = any(is_zip_file(p) for p in files_map.values())

        if has_zip:
            responses, verdicts = _process_zip_submissions(
                files_map=files_map,
                assignment_id=assignment_id,
                language=language,
            )
        else:
            responses, verdicts = _process_single_file_submissions(
                files_map=files_map,
                submission_objects=submission_objects,
                assignment_id=assignment_id,
                language=language,
            )

        for tmp in temp_files:
            try:
                tmp.unlink(missing_ok=True)
                print(f" [>] Cleaned up temp file: {tmp}")
            except OSError as e:
                print(f" [!] Failed to delete temp file {tmp}: {e}")

        highest_score = max([v.composite_score for v in verdicts]) if verdicts else 0.0
        avg_score = sum([v.composite_score for v in verdicts]) / len(verdicts) if verdicts else 0.0
        suspicious_count = sum(1 for v in verdicts if v.verdict == Verdict.SUSPICIOUS)
        clear_count = len(verdicts) - suspicious_count

        duration_ms = int((time.time() - start_time) * 1000)
        print(f" [x] process_message completed in {duration_ms}ms. "
              f"Suspicious={suspicious_count}, Clear={clear_count}, "
              f"HighestScore={highest_score:.4f}, AvgScore={avg_score:.4f}")

        return {
            "AssignmentId": str(assignment_id) if assignment_id else None,
            "Status": "completed",
            "Error": None,
            "ProcessedAt": datetime.now(timezone.utc).isoformat(),
            "DurationMs": duration_ms,
            "Summary": {
                "TotalSubmissions": len(submission_objects),
                "TotalPairsAnalyzed": len(verdicts),
                "SuspiciousPairsCount": suspicious_count,
                "ClearPairsCount": clear_count,
                "HighestScore": float(highest_score),
                "AverageScore": float(avg_score)
            },
            "Submissions": responses
        }

    except Exception as e:
        print(f" [!] UNHANDLED EXCEPTION in process_message: {type(e).__name__}: {e}")
        print(f" [!] Full traceback:\n{traceback.format_exc()}")
        return make_failed_response(str(e))


def connect_rabbitmq():
    """Tries connecting to RabbitMQ with retries."""
    retries = 10
    delay = 5
    for i in range(retries):
        try:
            print(f" [>] Connecting to RabbitMQ at {config.RABBITMQ_HOST}:{config.RABBITMQ_PORT} "
                  f"vhost='{config.RABBITMQ_VHOST}' (attempt {i+1}/{retries})...")
            credentials = pika.PlainCredentials(config.RABBITMQ_USER, config.RABBITMQ_PASS)
            parameters = pika.ConnectionParameters(
                host=config.RABBITMQ_HOST,
                port=config.RABBITMQ_PORT,
                virtual_host=config.RABBITMQ_VHOST,
                credentials=credentials,
                connection_attempts=3,
                retry_delay=2
            )
            connection = pika.BlockingConnection(parameters)
            print(" [x] Connected to RabbitMQ successfully.")
            return connection
        except pika.exceptions.AMQPConnectionError as e:
            print(f" [!] RabbitMQ connection failed (attempt {i+1}/{retries}). Retrying in {delay}s... error: {e}")
            time.sleep(delay)
    raise RuntimeError("Failed to connect to RabbitMQ after all retries.")


def main():
    print(f" [*] Worker starting up at {datetime.now(timezone.utc).isoformat()}")
    print(f" [*] Config — REQUEST_QUEUE='{config.RABBITMQ_REQUEST_QUEUE}', "
          f"RESPONSE_QUEUE='{config.RABBITMQ_RESPONSE_QUEUE}', "
          f"BASE_PATH='{config.SUBMISSIONS_BASE_PATH}'")

    connection = connect_rabbitmq()
    channel = connection.channel()

    channel.queue_declare(queue=config.RABBITMQ_REQUEST_QUEUE, durable=True)
    channel.queue_declare(queue=config.RABBITMQ_RESPONSE_QUEUE, durable=True)
    print(f" [*] Queues declared. Waiting for requests on '{config.RABBITMQ_REQUEST_QUEUE}'. To exit press CTRL+C")

    def callback(ch, method, properties, body):
        print(f"\n{'='*60}")
        print(f" [x] Received message — size={len(body)} bytes, "
              f"delivery_tag={method.delivery_tag}, "
              f"timestamp={datetime.now(timezone.utc).isoformat()}")
        try:
            response_payload = process_message(body)
            ch.basic_publish(
                exchange='',
                routing_key=config.RABBITMQ_RESPONSE_QUEUE,
                body=json.dumps(response_payload),
                properties=pika.BasicProperties(delivery_mode=2)
            )
            print(f" [x] Response published to '{config.RABBITMQ_RESPONSE_QUEUE}' — "
                  f"AssignmentId={response_payload['AssignmentId']}, "
                  f"Status={response_payload['Status']}, "
                  f"DurationMs={response_payload['DurationMs']}")
        except Exception as e:
            print(f" [!] Unexpected error in callback (outside process_message): {type(e).__name__}: {e}")
            print(f" [!] Traceback:\n{traceback.format_exc()}")
        finally:
            ch.basic_ack(delivery_tag=method.delivery_tag)
            print(f" [>] Message acknowledged (delivery_tag={method.delivery_tag})")
            print(f"{'='*60}\n")

    channel.basic_qos(prefetch_count=1)
    channel.basic_consume(queue=config.RABBITMQ_REQUEST_QUEUE, on_message_callback=callback)

    try:
        channel.start_consuming()
    except KeyboardInterrupt:
        print("\n [*] KeyboardInterrupt received. Stopping worker...")
        channel.stop_consuming()
    finally:
        connection.close()
        print(" [*] RabbitMQ connection closed. Worker stopped.")


if __name__ == "__main__":
    main()