//api/auth/signInWithEmail.ts

// import {
//   initializeAuth,
//   createUserWithEmailAndPassword,
//   signInWithEmailAndPassword,
//   signOut,
//   User,
// } from 'firebase/auth';
// import { app } from './firebaseConfig';
import AsyncStorage from "@react-native-async-storage/async-storage";
import axios from 'axios';
import { User } from "@/app/types/user";
import * as SecureStore from 'expo-secure-store';

const BASEURL = process.env.EXPO_PUBLIC_SERVER_URL || 'http://10.0.0.11:8080';

export async function registerWithEmail(email: string, password: string, firstname :string, lastname: string, nationality :string|null) {

    await axios.post(`${BASEURL}/auth/register`, {
      firstname: firstname,
      lastname: lastname,
      nationality: nationality,
      email: email,
      password: password,
    },
    ).then((response) => async () =>{ 
        if (response.status !== 200) {
          throw new Error('Failed to register user in Supabase');
        }
        const user = response.data.user as User;
        const accessToken = response.data.access_token;
        const refreshToken = response.data.refresh_token;

        //store user data in AsyncStorage
        AsyncStorage.setItem('user', JSON.stringify({
          ...user,}));
        //store tokens in secure storage
        await SecureStore.setItemAsync('accessToken', accessToken);
        await SecureStore.setItemAsync('refreshToken', refreshToken);

        return user;

    }).catch((error) => {
      console.error('Error registering user in Supabase:', error);
      //deleting from firebase
      throw new Error('Error registering user in Supabase: ' + error.message);
    });
}

export async function loginWithEmail(email: string, password: string) {

  await axios.post(`${BASEURL}/auth/login`, {
      email: email,
      password: password,
    }).then(async (response) => {

      if (response.status !== 200) {
        throw new Error('Failed to login user in Supabase');
      }

      const user = response.data.user as User;
      const accessToken = response.data.access_token;
      const refreshToken = response.data.refresh_token;

      //store user data in AsyncStorage
      await AsyncStorage.setItem('user', JSON.stringify({
        ...user,
      }));
      
      //store tokens in localStorage
       
      console.log("storing tokens in secure storage");
      await SecureStore.setItemAsync('accessToken', accessToken);
      await SecureStore.setItemAsync('refreshToken', refreshToken);
      console.log('User logged in successfully:');

      return user;
    }).catch((error) => {
      console.error('Error logging in user in Supabase:', error);
      throw new Error('Error logging in user in Supabase: ' + error.message);
    }
  );
}





export async function logout(): Promise<void> {
    //remove user data from AsyncStorage
    await AsyncStorage.removeItem('user');
    //remove tokens from localStorage
    localStorage.removeItem('access_token');
    localStorage.removeItem('refresh_token');
}


export async function getCurrentUser(): Promise<User | null> {
  // Try retrieving from AsyncStorage
  const storedUser = await AsyncStorage.getItem('user');
  if (storedUser) {
    try {
      const u = JSON.parse(storedUser) as User;
      return u;
    } catch (e) {
      console.error('Failed to parse stored user:', e);
    }
  }

  console.log('No user currently logged in');
  return null;
}