# Greyboard Infrastructure

Deployment and local orchestration configuration for the Greyboard stack.

## Docker Compose

[`docker-compose.yml`](./docker-compose.yml) orchestrates all 6 services:

| Service | Source / Image | Port(s) |
|---|---|---|
| `frontend` | `../apps/web` | `4200 -> 80` |
| `backend` | `../services/api` | `5112 -> 8080` |
| `sqlserver` | `mcr.microsoft.com/mssql/server:2022-latest` | `1433` |
| `rabbitmq` | `rabbitmq:3-management` | `5672`, `15672` |
| `plagiarism-worker` | `plagiarism_detection-main-worker:latest` (see [`services/ai`](../services/ai/README.md)) | — |
| `proctengine-worker` | `proctengine-detector-worker:latest` (see [`services/ai`](../services/ai/README.md)) | — |

### Commands

From the repository root:

```bash
# Start all services
docker compose -f infra/docker-compose.yml up -d
# or: npm run docker:up

# Stop all services
docker compose -f infra/docker-compose.yml down
# or: npm run docker:down

# Follow logs
docker compose -f infra/docker-compose.yml logs -f
# or: npm run docker:logs
```
