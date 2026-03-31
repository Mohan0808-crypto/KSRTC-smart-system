# Mobile Frontend Guide

Use one of these based on what you want on mobile.

## Option A: Native Android App (recommended)

This does not require hosting frontend separately.

### Run in debug on Android

```powershell
npm run run:android:prod
```

### Build APK for install/share

```powershell
npm run build:apk:prod
```

Install APK on phone and app will call:

```text
https://ksrtcbackedn.onrender.com/api
```

## Option B: Frontend in Mobile Browser

Your current backend URL root (`https://ksrtcbackedn.onrender.com/`) is backend-only and returns 404 for frontend.

To open frontend in phone browser, host Flutter web build on a static host (Firebase Hosting / Netlify / Vercel / GitHub Pages):

### Build web with production API URL

```powershell
npm run build:web:prod
```

Then deploy folder:

```text
build/web
```

After deploy, open that frontend URL on your phone.

## Quick check

Backend health:

```text
https://ksrtcbackedn.onrender.com/api/health
```

Should return status ok.
