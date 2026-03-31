# Firebase Unified Deploy (Frontend + Backend Together)

This project is now configured so Flutter web frontend and backend API deploy together in Firebase.

## What is already configured

- Firebase Hosting serves `build/web`
- `/api/**` is rewritten to Firebase Cloud Function `api`
- Existing Node backend is exported as Cloud Function from `backend/index.js`
- Web app API base URL uses same-origin `/api` by default

## One-time requirement (needed for backend functions)

Cloud Functions deployment for this project requires **Blaze plan**.

Upgrade URL:

https://console.firebase.google.com/project/ksrtc-7d553/usage/details

## Deploy commands

Run from project root:

```powershell
flutter build web --release
firebase deploy --only "hosting,functions" --project ksrtc-7d553
```

## Environment variables for backend (Functions)

Set these before deploying functions:

- `DB_HOST`
- `DB_PORT`
- `DB_USER`
- `DB_PASSWORD`
- `DB_NAME`
- `JWT_SECRET`
- `JWT_EXPIRES_IN`

(Use Firebase Functions environment/secret configuration in console or CLI.)

## Local emulator test (frontend + backend together)

```powershell
cd backend
npm install
cd ..
flutter build web --release
firebase emulators:start --only "hosting,functions" --project ksrtc-7d553
```

Then open emulator Hosting URL and app API calls will go to `/api`.
