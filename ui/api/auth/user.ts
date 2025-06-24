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
import axios from 'axios';

const auth = initializeAuth(app)
const BASEURL = process.env.EXPO_PUBLIC_SERVER_URL || 'http://10.0.0.6:8080';
console.log('BASEURL:', BASEURL);

export async function registerWithEmail(email: string, password: string, firstname :string, lastname: string, nationality :string|null): Promise<User> {

    const userCredential = await createUserWithEmailAndPassword(auth, email, password);
    const idToken = await userCredential.user.getIdToken(/* forceRefresh? */ true);
    console.log('User registered:', userCredential);
    //store user data in AsyncStorage
    await AsyncStorage.setItem('user', JSON.stringify({
      ...userCredential.user,
      firstname,
      lastname
    }
  ));

    //copy to supabase
    await axios.post(`${BASEURL}/auth/register`, {
      firstname: firstname,
      lastname: lastname,
      nationality: nationality,
    },
    { headers: { Authorization: `Bearer ${idToken}` } }
    ).then((response) => {
      if (response.status !== 200) {
        throw new Error('Failed to register user in Supabase');
      }
    }).catch((error) => {
      console.error('Error registering user in Supabase:', error);
      //deleting from firebase
      userCredential.user.delete();
      throw new Error('Error registering user in Supabase: ' + error.message);
    });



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