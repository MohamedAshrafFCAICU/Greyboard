# Greyboard LMS — 100% Free-Tier Cloud Deployment Guide (No Credit Card)

This guide covers deploying the full Greyboard platform on **completely free tiers with no credit card**:

- **Frontend (Angular 18) + Backend (.NET 8 API) + SQL Server:** **MonsterASP Free Tier** (single IIS site serving both the Angular SPA and the `/api` backend, plus 1 GB SQL Server database)
- **Plagiarism Detection AI (Python FastAPI):** **Render Free Tier** (Docker Web Service, 512 MB RAM, using zero-PyTorch low-RAM mode with **Hugging Face Inference API** for `all-MiniLM-L6-v2` semantic embeddings + automatic `scikit-learn` fallback)
- **Quiz Cheating Detection AI:** Gracefully disabled via `MessageBrokerSettings:Enabled = false` so quizzes and submissions continue to work without errors.

---

## Architecture Overview

```
Browser (Users)
   │  HTTPS (same origin — zero CORS issues)
   ▼
MonsterASP Free Tier (Windows IIS, .NET 8, 256 MB RAM)
   ├── /                                  → Angular 18 SPA (wwwroot/index.html)
   ├── /api/*                             → ASP.NET Core 8 Web API
   ├── /api/internal/plagiarism/callback  ← Async webhook callback (X-API-Key)
   ├── /uploads/*                         → Static uploaded files (wwwroot/uploads)
   ├── SQL Server                         → MonsterASP 1 GB MSSQL database
   │
   │  1) HTTPS POST /api/plagiarism/check-async (files + callbackUrl + X-API-Key) → 202 Accepted (< 1s)
   ▼
Render Free Tier (Docker, 512 MB RAM, Dockerfile.render)
   └── FastAPI + Background Worker Queue + Plagiarism AI
       ├── Syntax (N-gram + LCS) + MinHash Fingerprinting + Tree-sitter AST Structural
       ├── Semantic Embeddings via HF Inference Router (or scikit-learn fallback, ~150 MB RAM total)
       └── 2) When ML completes → HTTPS POST back to /api/internal/plagiarism/callback (with 5 retries)
```

---

## Part 1 — Deploy Plagiarism AI to Render Free Tier (No Credit Card)

### 1. Push your latest code to GitHub
Make sure `render.yaml` and `services/ai/plagiarism-detection-main/` (including `Dockerfile.render` and `requirements.render.txt`) are pushed to your GitHub repository.
*(Remember: do **not** push `appsettings.Production.json` if it contains secrets!)*

### 2. Deploy on Render
1. Sign up / log in at [https://dashboard.render.com](https://dashboard.render.com) with GitHub (**no credit card required**).
2. Click **New + → Blueprint** (recommended — uses `render.yaml` automatically) **OR** **New + → Web Service**:
   - If using **Blueprint**: select your GitHub repository → Render automatically detects `greyboard-plagiarism-ai` with `Dockerfile.render` and `Free` plan.
   - If using **Web Service** manually:
     - **Root Directory:** `services/ai/plagiarism-detection-main`
     - **Language / Runtime:** `Docker`
     - **Dockerfile Path:** `./Dockerfile.render`
     - **Instance Type:** `Free`
     - **Health Check Path:** `/health`
3. Set these **Environment Variables** in Render:
   | Key | Value | Required? |
   |---|---|---|
   | `EMBEDDING_PROVIDER` | `auto` | Yes |
   | `PLAGIARISM_API_KEY` | Same key as `PlagiarismServiceSettings:ApiKey` in `appsettings.Production.json` | Yes |
   | `HF_API_TOKEN` | A Hugging Face token with **Inference** permission (for free `all-MiniLM-L6-v2` semantic embeddings; if omitted, automatically falls back to lightweight `scikit-learn` cosine embeddings) | Recommended |
   | `ALLOWED_CALLBACK_ORIGINS` | `https://<YOUR_SITE>.runasp.net` (set after Part 2 Step 1) | Recommended |
4. Click **Deploy** (builds in ~2–3 minutes).

### 3. Verify the AI service
Once Render shows **Live**, open:
```
https://<YOUR-RENDER-SERVICE>.onrender.com/health
```
Expected response:
```json
{
  "status": "healthy",
  "service": "Greyboard Plagiarism Detection AI",
  "embeddingProvider": "hf_inference",
  "authEnabled": true,
  "asyncWebhookEnabled": true
}
```
*(If `HF_API_TOKEN` is not set, `"embeddingProvider"` will cleanly show `"lightweight"`.)*

---

## Part 2 — Deploy Frontend + Backend to MonsterASP Free Tier (No Credit Card)

### 1. Create your MonsterASP Website & SQL Server Database
1. Sign up / log in at [https://www.monsterasp.net](https://www.monsterasp.net) (free tier, no credit card).
2. Create **1 Website** (e.g., `greyboard.runasp.net`) with **.NET 8** selected.
3. Enable free **Let's Encrypt SSL** for your subdomain in the MonsterASP control panel.
4. Create **1 MSSQL Database** and copy its `Server`, `Database`, `User Id`, and `Password`.

### 2. Build the combined Frontend + Backend ZIP
Run from the repository root:

```powershell
.\scripts\build-monsterasp.ps1 `
  -SkipFrontendBuild `
  -SqlConnectionString "Server=<DB_HOST>;Database=<DB_NAME>;User Id=<DB_USER>;Password=<DB_PASS>;TrustServerCertificate=True;Encrypt=True;MultipleActiveResultSets=true" `
  -SiteUrl "https://<YOUR_SITE>.runasp.net" `
  -PlagiarismServiceUrl "https://<YOUR-RENDER-SERVICE>.onrender.com"
```

This creates `deploy/greyboard-monsterasp.zip` with your live DB, CORS, Email, `CallbackUrl`, and Render AI URL configured.

### 3. Upload & Extract to MonsterASP
1. In the MonsterASP control panel, **Stop** your site (if running).
2. Open **File Manager** (or connect via FTP), go to the site root (`wwwroot`), and clear any default placeholder file.
3. Upload `deploy/greyboard-monsterasp.zip`, click **Extract**, and delete the `.zip`.
4. **Start** your site.

### 4. Verify End-to-End
1. Visit `https://<YOUR_SITE>.runasp.net/health` → `{"status":"Healthy", ...}`.
2. Visit `https://<YOUR_SITE>.runasp.net/` → Angular login page loads (seeded admin: `admin@greyboard.com` / `AdminPassword123!` — change immediately).
3. Test plagiarism detection with 2 student submissions on an assignment with **Check Plagiarism** enabled; after the due date, MonsterASP posts the files asynchronously (`202 Accepted`) to Render, Render runs detection and calls `/api/internal/plagiarism/callback`, and the report appears in **Show Submissions → Plagiarism Report**.
