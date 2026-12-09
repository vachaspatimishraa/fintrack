# Deploying FinTrack for Free (Render + Neon + Brevo + GitHub Releases)

This guide deploys the **FinTrack** Node.js + Fastify + PostgreSQL backend at **$0/month** (no credit card required) and rebuilds the Android APKs so users can download and use the live app.

---

## Architecture Overview

- **Backend API (`backend/`):** Render Free Web Service (`render.yaml` + `backend/Dockerfile`, auto-HTTPS).
- **PostgreSQL (`sql/001_init.sql`):** Neon Free Tier (1 GB permanent Postgres — unlike Render's free DB, Neon does not expire after 30 days). `backend/dist/server.js` runs schema migrations automatically on startup.
- **Email OTP & Security Alerts:** Brevo SMTP (`smtp-relay.brevo.com:587`, 300 emails/day free).
- **App Distribution:** GitHub Releases on `vachaspatimishraa/fintrack` built against your live `https://...` backend URL.
- *(Optional)* **Receipt Storage:** Cloudflare R2 (`STORAGE_MODE=s3`, 10 GB free) if you want uploaded receipt images to survive Render container restarts.

---

## Step 1: Create Your Free PostgreSQL Database (Neon)

1. Sign up at [neon.tech](https://neon.tech) (no credit card required).
2. Create a new project named **`fintrack`**.
3. Copy the **Connection String** (make sure **Pooled** or direct `postgresql://...?sslmode=require` is copied — keep it private).

*(Optional: If migrating old Supabase user/transaction rows, run `npm run migrate:supabase` from `backend/` once locally with `DATABASE_URL` pointing to Neon.)*

---

## Step 2: Deploy the Backend API (Render Free Web Service)

1. Push the latest repo (including `render.yaml` and `backend/.dockerignore`) to GitHub.
2. Sign up at [render.com](https://render.com) with your GitHub account (no credit card required).
3. Click **New + → Blueprint** and select `vachaspatimishraa/fintrack` (Render reads `render.yaml` automatically), **or** click **New + → Web Service** with:
   - **Root Directory:** `backend`
   - **Runtime:** `Docker`
   - **Instance Type:** `Free`
   - **Health Check Path:** `/health`
4. Fill in the prompted environment variables (`sync: false` fields):
   - `DATABASE_URL` → your Neon Postgres connection string
   - `APP_BASE_URL` → your Render service URL (e.g. `https://fintrack-backend.onrender.com`, no trailing slash — update this right after Render creates the service URL if needed)
   - `GOOGLE_WEB_CLIENT_ID` → `141496772864-7v9h9kaqrs3fv7o9qqf8gjng1ungu9qr.apps.googleusercontent.com`
   - `SMTP_USER` → your Brevo SMTP login (from Brevo SMTP & API settings)
   - `SMTP_PASS` → your Brevo SMTP key
   - `SMTP_FROM` → `Elvyntra <vachaspatimishraa@gmail.com>`
5. Wait for the first build to complete, then verify:
   - `https://<your-service>.onrender.com/health` → `{"status":"ok",...}`
   - `https://<your-service>.onrender.com/health/ready` → `{"status":"ready",...}` (confirms Neon PostgreSQL connected and tables migrated)

---

## Step 3: Update Google Cloud Console for Production

1. Open [Google Cloud Console → APIs & Services → Credentials](https://console.cloud.google.com/apis/credentials).
2. Edit your Web OAuth Client (`141496772864-7v9h9kaqrs3fv7o9qqf8gjng1ungu9qr.apps.googleusercontent.com`):
   - **Authorized JavaScript origins:** add `https://<your-service>.onrender.com`
   - **Authorized redirect URIs:** add `https://<your-service>.onrender.com/v1/auth/google/callback`
3. If building a release-signed Android APK with your own `.jks` keystore, ensure your Android OAuth Client ID (`com.fintrack.app`) also includes your release keystore's **SHA-1** fingerprint.

---

## Step 4: Rebuild Production Android APKs & Publish Release

Never distribute APKs compiled with `API_BASE_URL=http://localhost:8080`. Build against your live Render URL:

```bash
cd frontend

flutter build apk --release --split-per-abi \
  --dart-define=API_BASE_URL=https://<your-service>.onrender.com \
  --dart-define=GOOGLE_WEB_CLIENT_ID=141496772864-7v9h9kaqrs3fv7o9qqf8gjng1ungu9qr.apps.googleusercontent.com

flutter build apk --release \
  --dart-define=API_BASE_URL=https://<your-service>.onrender.com \
  --dart-define=GOOGLE_WEB_CLIENT_ID=141496772864-7v9h9kaqrs3fv7o9qqf8gjng1ungu9qr.apps.googleusercontent.com
```

Upload the resulting APKs (`app-arm64-v8a-release.apk`, `app-armeabi-v7a-release.apk`, `app-x86_64-release.apk`, `app-release.apk`) to your GitHub Release `FinTrack` matching the filenames in [`README.md`](README.md).
