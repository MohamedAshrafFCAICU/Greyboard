---
title: Greyboard Plagiarism Detection AI
emoji: 🔍
colorFrom: blue
colorTo: indigo
sdk: docker
app_port: 7860
pinned: false
---

# Greyboard Plagiarism Detection AI Service

Multi-strategy plagiarism detection engine (Text, Source Code, and ZIP/RAR archives) powering Greyboard LMS.

## Endpoints

- `GET /` — Service status
- `GET /health` — Health & model readiness probe
- `POST /api/plagiarism/check-async` — Async webhook plagiarism check (`202 Accepted` immediately, then `POST`s result JSON back to `callbackUrl` with retries and `X-API-Key`)
- `POST /api/plagiarism/check` — Synchronous multipart plagiarism check fallback
- `GET /api/plagiarism/jobs/{jobId}` — Inspect async job status

## Optional Environment Secrets

- `PLAGIARISM_API_KEY` — Shared secret required in `X-API-Key` for incoming requests and sent back on webhook callbacks
- `ALLOWED_CALLBACK_ORIGINS` — Optional comma-separated allowlist of callback origins (e.g., `https://yoursite.runasp.net`)
