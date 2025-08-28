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
import { User } from "@/types/user";
import * as SecureStore from 'expo-secure-store';
import api from '@/api/axios/axios-api';

export async function registerWithEmail(email: string, password: string, firstname :string, lastname: string, nationality :string|null) {

    await api.post(`/auth/register`, {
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
        await SecureStore.setItemAsync('accessToken', String(accessToken));
        await SecureStore.setItemAsync('refreshToken', String(refreshToken));

        return user;

    }).catch((error) => {
      console.error('Error registering user in Supabase:', error);
      //deleting from firebase
      throw new Error('Error registering user in Supabase: ' + error.message);
    });
}

export async function loginWithEmail(email: string, password: string) {

  await api.post(`/auth/login`, {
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
      
      //store tokens in secure storage
       
      console.log("storing tokens in secure storage, accestoken: ", accessToken, ", refreshtoken: ", refreshToken);
      await SecureStore.setItemAsync('accessToken', String(accessToken));
      await SecureStore.setItemAsync('refreshToken', String(refreshToken));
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
    //remove tokens from SecureStore
    await SecureStore.deleteItemAsync('accessToken');
    await SecureStore.deleteItemAsync('refreshToken');
}



export async function getValidAccessToken(): Promise<string | null> {
  const accessToken = await SecureStore.getItemAsync('accessToken');
  if (!accessToken) return null;
  
  return accessToken;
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