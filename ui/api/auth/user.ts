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

// Create axios instance for authenticated requests
export const authenticatedAxios = axios.create({
  baseURL: BASEURL,
});

// Request interceptor to add auth token
authenticatedAxios.interceptors.request.use(async (config) => {
  const accessToken = await SecureStore.getItemAsync('accessToken');
  if (accessToken) {
    config.headers.Authorization = `Bearer ${accessToken}`;
  }
  return config;
});

// Response interceptor to handle token refresh
authenticatedAxios.interceptors.response.use(
  (response) => response,
  async (error) => {
    const originalRequest = error.config;
    
    if (error.response?.status === 401 && !originalRequest._retry) {
      originalRequest._retry = true;
      
      const newToken = await refreshToken();
      if (newToken) {
        originalRequest.headers.Authorization = `Bearer ${newToken}`;
        return authenticatedAxios(originalRequest);
      }
    }
    
    return Promise.reject(error);
  }
);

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
      
      //store tokens in secure storage
       
      console.log("storing tokens in secure storage");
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


export async function refreshToken(): Promise<string | null> {
  try {
    const refreshToken = await SecureStore.getItemAsync('refreshToken');
    if (!refreshToken) {
      console.log('No refresh token available');
      return null;
    }

    const response = await axios.post(`${BASEURL}/auth/refresh`, {}, {
      headers: {
        'X-Refresh-Token': refreshToken
      }
    });

    if (response.status === 200) {
      const newAccessToken = response.data.access_token;
      const newRefreshToken = response.data.refresh_token;
      
      await SecureStore.setItemAsync('accessToken', newAccessToken);
      if (newRefreshToken) {
        await SecureStore.setItemAsync('refreshToken', newRefreshToken);
      }
      
      return newAccessToken;
    }
  } catch (error) {
    console.error('Token refresh failed:', error);
    await logout();
  }
  return null;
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