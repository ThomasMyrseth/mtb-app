// app/api.ts
import axios, { AxiosInstance } from 'axios';
import { router } from 'expo-router';
import * as SecureStore from 'expo-secure-store';

const serverUrl = process.env.EXPO_PUBLIC_SERVER_URL!;
const api: AxiosInstance = axios.create({
  baseURL: serverUrl,
  headers: { 'Content-Type': 'application/json' },
  withCredentials: true,
});
// 1) Attach bearer token and refresh token on every request
api.interceptors.request.use(async config => {
  const token = await SecureStore.getItemAsync('accessToken');
  const refreshToken = await SecureStore.getItemAsync('refreshToken');
  
  if (token) config.headers!['Authorization'] = `Bearer ${token}`;
  if (refreshToken) config.headers!['X-Refresh-Token'] = refreshToken;
  
  if (!token) {
    console.warn('No access token found, requests may fail.');
  }
  if (!refreshToken) {
    console.warn('No refresh token found, requests may fail.');
  }
  return config;
});

// 2) Handle token refresh and persist rotated tokens
api.interceptors.response.use(
  response => {
    const newToken = response.headers['X-New-Access-Token'];
    if (newToken) SecureStore.setItemAsync('accessToken', newToken);
    const newRefreshToken = response.headers['X-New-Refresh-Token'];
    if (newRefreshToken) SecureStore.setItemAsync('refreshToken', newRefreshToken);
    return response;
  },
  async error => {    
    console.error('API request failed:', error.message);
    router.push('/auth/login'); // Redirect to login on error
    
    return Promise.reject(error);
  }
);

export default api;