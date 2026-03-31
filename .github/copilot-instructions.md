# AI Coding Agent Instructions

## Repository Overview
- Flutter app in root (`lib/`, `android/`, `pubspec.yaml`).
- Node backend in `backend/` (Express + MySQL).
- Public backend base URL currently used by frontend scripts: `https://ksrtcbackedn.onrender.com/api`.

## Working Commands
- Web run: `npm run start:all`
- Mobile run: `npm run start:mobile`
- Android run (prod API): `npm run run:android:prod`
- Build APK (prod API): `npm run build:apk:prod`
- Build web (prod API): `npm run build:web:prod`
- Backend only: `npm run start:backend`

## Coding Notes
- Keep API route changes consistent across `backend/app.js` and route files in `backend/routes/`.
- Prefer schema-compatible SQL (existing DB has mixed legacy/new columns).
- Do not reintroduce container-specific files or instructions unless explicitly requested.

## Validation
- Backend health check: `/api/health`
- Deployment fingerprint endpoint: `/api/version`
- Validate Flutter changes with targeted builds/runs for affected platform(s).
