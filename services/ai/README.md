# Greyboard AI Services

This directory houses the independently run AI backend services for **Greyboard LMS**. Because these workers run as standalone services communicating asynchronously with `services/api` over RabbitMQ, they live under `services/ai/`.

## Services

| Service | Container | Input Queue | Output Queue | Shared Volumes |
|---|---|---|---|---|
| **Plagiarism Detection Worker** | `greyboard-plagiarism-worker` | `plagiarism-check-queue` | `plagiarism-result-queue` | — |
| **ProctEngine Cheating Detector** | `greyboard-proctengine-worker` | `cheating-detection-queue` | `cheating-detection-result-queue` | `violation-captures:/app/violation_captures` |

## Expected Structure

When adding or migrating the Python worker source code into this repository, place each worker in its own subfolder with its own `Dockerfile`:

```text
services/ai/
├── plagiarism-worker/    # Plagiarism detection consumer/producer service
└── proctengine-worker/   # Quiz proctoring & violation capture analysis service
```

Once a worker's source and `Dockerfile` are added here, update its service entry in [`infra/docker-compose.yml`](../../infra/docker-compose.yml) to build from `../services/ai/<worker-name>` instead of relying on a prebuilt local image (`pull_policy: never`).

## Environment Variables

Both workers receive the following RabbitMQ connection variables from Docker Compose:

- `RABBITMQ_HOST` (default in Compose: `rabbitmq`)
- `RABBITMQ_PORT` (default in Compose: `5672`)
- `RABBITMQ_USER`
- `RABBITMQ_PASS`
