//api/auth/firebaseConfig.ts

// Import the functions you need from the SDKs you need
import { initializeApp } from "firebase/app";
// TODO: Add SDKs for Firebase products that you want to use
// https://firebase.google.com/docs/web/setup#available-libraries

// Your web app's Firebase configuration
// For Firebase JS SDK v7.20.0 and later, measurementId is optional
const firebaseConfig = {
  apiKey: "AIzaSyB1h3AeOQrKJcynZBI5iiuR2mxaTW9Q0LA",
  authDomain: "mtb-app-2301.firebaseapp.com",
  projectId: "mtb-app-2301",
  storageBucket: "mtb-app-2301.firebasestorage.app",
  messagingSenderId: "631391944000",
  appId: "1:631391944000:web:e58cf1f425e14731f14ea5",
  measurementId: "G-GPNGNRLZLB"
};

// Initialize Firebase
export const app = initializeApp(firebaseConfig);