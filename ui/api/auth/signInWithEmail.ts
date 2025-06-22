//api/auth/signInWithEmail.ts

import {
  initializeAuth,
  createUserWithEmailAndPassword,
  signInWithEmailAndPassword,
  signOut,
  User,
} from 'firebase/auth';
import { app } from './firebaseConfig';

const auth = initializeAuth(app);

export async function registerWithEmail(email: string, password: string): Promise<User> {
    const userCredential = await createUserWithEmailAndPassword(auth, email, password);
    console.log('User registered:', userCredential);
    return userCredential.user;
}

export async function loginWithEmail(email: string, password: string): Promise<User> {
    const userCredential = await signInWithEmailAndPassword(auth, email, password);
    console.log('User logged in:', userCredential);
    return userCredential.user;
}

export async function logout(): Promise<void> {
      await signOut(auth);
}