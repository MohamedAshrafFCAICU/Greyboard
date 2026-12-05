import sys
import json
import pika
import time
import traceback
from pathlib import Path
from datetime import datetime, timezone

project_root = str(Path(__file__).resolve().parent.parent)
if project_root not in sys.path:
    sys.path.insert(0, project_root)

import config
from core.service import (
    get_case_insensitive,
    make_failed_response,
    resolve_submission_files_from_message,
    run_plagiarism_check,
)


def process_message(body: bytes) -> dict:
    """Parses PlagiarismCheckMessage body, runs batch detection, and generates report responses."""
    start_time = time.time()
    print(f" [>] process_message started at {datetime.now(timezone.utc).isoformat()}")

    try:
        data = json.loads(body.decode("utf-8"))
        print(f" [>] Message parsed successfully. Top-level keys: {list(data.keys())}")
    except Exception as e:
        print(f" [!] FATAL: Failed to parse message body as JSON: {e}")
        print(f"     Raw body (first 500 chars): {body[:500]}")
        raise

    assignment_id = get_case_insensitive(data, "AssignmentId")
    submission_objects = get_case_insensitive(data, "SubmissionObjects", []) or []
    options = get_case_insensitive(data, "Options", {}) or {}
    risk_threshold = get_case_insensitive(options, "RiskThreshold")
    language = get_case_insensitive(options, "Language") or "en"

    print(f" [>] AssignmentId     : {assignment_id}")
    print(f" [>] SubmissionObjects: {len(submission_objects)} item(s)")
    print(f" [>] RiskThreshold    : {risk_threshold}")
    print(f" [>] Language         : {language}")

    temp_files: list[Path] = []
    try:
        submissions_files, submission_ids, temp_files = resolve_submission_files_from_message(
            submission_objects
        )
        print(
            f" [>] File resolution complete. "
            f"{len(submissions_files)}/{len(submission_objects)} submission(s) resolved."
        )

        return run_plagiarism_check(
            assignment_id=str(assignment_id) if assignment_id else None,
            submissions_files=submissions_files,
            submission_ids=submission_ids,
            risk_threshold=risk_threshold,
            language=language,
        )
    except Exception as e:
        print(f" [!] UNHANDLED EXCEPTION in process_message: {type(e).__name__}: {e}")
        print(f" [!] Full traceback:\n{traceback.format_exc()}")
        return make_failed_response(assignment_id, len(submission_objects), str(e), start_time)
    finally:
        for tmp in temp_files:
            try:
                tmp.unlink(missing_ok=True)
                print(f" [>] Cleaned up temp file: {tmp}")
            except OSError as e:
                print(f" [!] Failed to delete temp file {tmp}: {e}")


def connect_rabbitmq():
    """Tries connecting to RabbitMQ with retries."""
    retries = 10
    delay = 5
    for i in range(retries):
        try:
            print(
                f" [>] Connecting to RabbitMQ at {config.RABBITMQ_HOST}:{config.RABBITMQ_PORT} "
                f"vhost='{config.RABBITMQ_VHOST}' (attempt {i + 1}/{retries})..."
            )
            credentials = pika.PlainCredentials(config.RABBITMQ_USER, config.RABBITMQ_PASS)
            parameters = pika.ConnectionParameters(
                host=config.RABBITMQ_HOST,
                port=config.RABBITMQ_PORT,
                virtual_host=config.RABBITMQ_VHOST,
                credentials=credentials,
                connection_attempts=3,
                retry_delay=2,
            )
            connection = pika.BlockingConnection(parameters)
            print(" [x] Connected to RabbitMQ successfully.")
            return connection
        except pika.exceptions.AMQPConnectionError as e:
            print(
                f" [!] RabbitMQ connection failed (attempt {i + 1}/{retries}). "
                f"Retrying in {delay}s... error: {e}"
            )
            time.sleep(delay)
    raise RuntimeError("Failed to connect to RabbitMQ after all retries.")


def main():
    print(f" [*] Worker starting up at {datetime.now(timezone.utc).isoformat()}")
    print(
        f" [*] Config — REQUEST_QUEUE='{config.RABBITMQ_REQUEST_QUEUE}', "
        f"RESPONSE_QUEUE='{config.RABBITMQ_RESPONSE_QUEUE}', "
        f"BASE_PATH='{config.SUBMISSIONS_BASE_PATH}'"
    )

    connection = connect_rabbitmq()
    channel = connection.channel()

    channel.queue_declare(queue=config.RABBITMQ_REQUEST_QUEUE, durable=True)
    channel.queue_declare(queue=config.RABBITMQ_RESPONSE_QUEUE, durable=True)
    print(
        f" [*] Queues declared. Waiting for requests on '{config.RABBITMQ_REQUEST_QUEUE}'. "
        "To exit press CTRL+C"
    )

    def callback(ch, method, properties, body):
        print(f"\n{'=' * 60}")
        print(
            f" [x] Received message — size={len(body)} bytes, "
            f"delivery_tag={method.delivery_tag}, "
            f"timestamp={datetime.now(timezone.utc).isoformat()}"
        )
        try:
            response_payload = process_message(body)
            ch.basic_publish(
                exchange="",
                routing_key=config.RABBITMQ_RESPONSE_QUEUE,
                body=json.dumps(response_payload),
                properties=pika.BasicProperties(delivery_mode=2),
            )
            print(
                f" [x] Response published to '{config.RABBITMQ_RESPONSE_QUEUE}' — "
                f"AssignmentId={response_payload['AssignmentId']}, "
                f"Status={response_payload['Status']}, "
                f"DurationMs={response_payload['DurationMs']}"
            )
        except Exception as e:
            print(
                f" [!] Unexpected error in callback (outside process_message): "
                f"{type(e).__name__}: {e}"
            )
            print(f" [!] Traceback:\n{traceback.format_exc()}")
        finally:
            ch.basic_ack(delivery_tag=method.delivery_tag)
            print(f" [>] Message acknowledged (delivery_tag={method.delivery_tag})")
            print(f"{'=' * 60}\n")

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
