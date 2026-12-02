# MIC APK STORE

Discover Apps. Download Easily. Share Freely.

A responsive Android app discovery storefront built with React, Vite and Firebase.

## Features
- Search and browse apps by category
- Shareable app detail URLs using `?app=APP_ID`
- App detail pages with version, size, description and download action
- Responsive dark interface with MIC APK STORE branding
- Optional Firebase Firestore data loading for approved apps

## Local development
```bash
npm install
npm run dev
```

## Build
```bash
npm run build
```

## Firebase environment
Set these Vite environment variables in your deployment before enabling live app data:
- `VITE_FIREBASE_API_KEY`
- `VITE_FIREBASE_AUTH_DOMAIN`
- `VITE_FIREBASE_PROJECT_ID`
- `VITE_FIREBASE_STORAGE_BUCKET`
- `VITE_FIREBASE_APP_ID`

Create an `apps` Firestore collection. Public app reads are filtered to documents with `status: "approved"`.

**Security:** Do not put admin credentials in client code. Before enabling APK uploads, submissions, reviews or admin moderation, configure Firebase Authentication, Storage rules and Firestore security rules with server-verified admin permissions. Never make the APK storage bucket publicly writable.
