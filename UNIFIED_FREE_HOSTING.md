# Unified Frontend + Backend (Free)

You asked for frontend and backend together in one app, no separate backend.

This is now set up.

## Local one-command run

From project root:

```powershell
npm run start:all
```

What it does:
- Builds Flutter web (`build/web`)
- Starts Node backend
- Backend serves API under `/api/*`
- Backend also serves Flutter app from same server/domain

## Free hosting as one service

Use Render free plan with Docker (single web service):

- Config file: `render.yaml`
- Docker build: `Dockerfile`
- App runs on one URL (frontend + backend together)

### Deploy steps
1. Push code to GitHub.
2. In Render, create service from repo (or Blueprint from `render.yaml`).
3. Add env vars in Render:
   - `DB_HOST`
   - `DB_PORT`
   - `DB_USER`
   - `DB_PASSWORD`
   - `DB_NAME`
   - `JWT_SECRET`
   - `JWT_EXPIRES_IN`
4. Deploy.

After deploy:
- Frontend opens from same service URL
- API works at `https://<your-render-url>/api/...`

## Note

Render free web services may sleep when idle, so first request can be slow.
