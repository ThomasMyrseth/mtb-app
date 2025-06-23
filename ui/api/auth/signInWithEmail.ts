//api/auth/signInWithEmail.ts

import {
  initializeAuth,
  createUserWithEmailAndPassword,
  signInWithEmailAndPassword,
  signOut,
  User,
} from 'firebase/auth';
import { app } from './firebaseConfig';
import AsyncStorage from "@react-native-async-storage/async-storage";

const auth = initializeAuth(app)

export async function registerWithEmail(email: string, password: string, firstname :string, lastname: string): Promise<User> {
    const userCredential = await createUserWithEmailAndPassword(auth, email, password);
    console.log('User registered:', userCredential);
    //store user data in AsyncStorage
    await AsyncStorage.setItem('user', JSON.stringify({
      ...userCredential.user,
      firstname,
      lastname
    }));
    return userCredential.user;
}

export async function loginWithEmail(email: string, password: string): Promise<User> {
    const userCredential = await signInWithEmailAndPassword(auth, email, password);
    console.log('User logged in:', userCredential);
    //store user data in AsyncStorage
    await AsyncStorage.setItem('user', JSON.stringify({
      ...userCredential.user,
    }));
    return userCredential.user;
}

export async function logout(): Promise<void> {
    console.log('User logged out');
    //remove user data from AsyncStorage
    await AsyncStorage.removeItem('user');
    await signOut(auth);
}


export async function getCurrentUser(): Promise<User | null> {
  const user = auth.currentUser;
  if (user) {
    console.log('Current user, from memory:', user);
    return user;
  }

  // Try retrieving from AsyncStorage
  const storedUser = await AsyncStorage.getItem('user');
  if (storedUser) {
    try {
      const u = JSON.parse(storedUser) as User;
      console.log('Retrieved user from AsyncStorage:', u);
      return u;
    } catch (e) {
      console.error('Failed to parse stored user:', e);
    }
  }

  console.log('No user currently logged in');
  return null;
}