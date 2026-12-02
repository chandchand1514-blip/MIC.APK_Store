import { initializeApp } from 'firebase/app';
import { getFirestore } from 'firebase/firestore';
import { getStorage } from 'firebase/storage';
const config={apiKey:import.meta.env.VITE_FIREBASE_API_KEY,authDomain:import.meta.env.VITE_FIREBASE_AUTH_DOMAIN,projectId:import.meta.env.VITE_FIREBASE_PROJECT_ID,storageBucket:import.meta.env.VITE_FIREBASE_STORAGE_BUCKET,appId:import.meta.env.VITE_FIREBASE_APP_ID};
const configured=Boolean(config.apiKey&&config.projectId&&config.appId);
const app=configured?initializeApp(config):null;
export const db=app?getFirestore(app):null;
export const storage=app?getStorage(app):null;
export const storageReady=Boolean(storage);