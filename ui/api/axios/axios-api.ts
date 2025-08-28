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

// Helper function to refresh token
async function refreshToken(): Promise<string | null> {
  console.log("---refreshing token---")

  try {
    const refreshToken = await SecureStore.getItemAsync('refreshToken');
    if (!refreshToken) {
      console.log('No refresh token available');
      return null;
    }

    console.log("found refresh token", refreshToken)

    const response = await axios.post(`${serverUrl}/auth/refresh`, {}, {
      headers: {
        'X-Refresh-Token': refreshToken
      }
    });

    if (response.status === 200) {
      console.log("received respnse; ", response)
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
    // Clear tokens on refresh failure
    await SecureStore.deleteItemAsync('accessToken');
    await SecureStore.deleteItemAsync('refreshToken');
  }
  return null;
}

// 1) Attach bearer token and refresh token on every request
api.interceptors.request.use(async config => {
  const token = await SecureStore.getItemAsync('accessToken');
  const refreshTokenValue = await SecureStore.getItemAsync('refreshToken');
  
  if (token) config.headers!['Authorization'] = `Bearer ${token}`;
  if (refreshTokenValue) config.headers!['X-Refresh-Token'] = refreshTokenValue;
  
  if (!token) {
    console.warn('No access token found, requests may fail.');
  }
  if (!refreshTokenValue) {
    console.warn('No refresh token found, requests may fail.');
  }
  return config;
});

// 2) Handle token refresh on 401 errors and persist rotated tokens
api.interceptors.response.use(
  response => {
    // Handle token rotation from server headers
    const newToken = response.headers['X-New-Access-Token'];
    if (newToken) SecureStore.setItemAsync('accessToken', newToken);
    const newRefreshToken = response.headers['X-New-Refresh-Token'];
    if (newRefreshToken) SecureStore.setItemAsync('refreshToken', newRefreshToken);
    return response;
  },
  async error => {
    const originalRequest = error.config;
    
    // Handle 401 errors with token refresh
    if (error.response?.status === 401 && !originalRequest._retry) {
      originalRequest._retry = true;
      
      console.log('401 error detected, attempting token refresh...');
      const newToken = await refreshToken();
      
      if (newToken) {
        // Update the failed request with new token and retry
        originalRequest.headers.Authorization = `Bearer ${newToken}`;
        console.log('Token refreshed successfully, retrying original request...');
        return api(originalRequest);
      } else {
        // Refresh failed, redirect to login
        console.log('Token refresh failed, redirecting to login...');
        router.push('/auth/login');
      }
    } else if (error.response?.status === 401) {
      // Already retried once, redirect to login
      console.log('Retry already attempted, redirecting to login...');
      router.push('/auth/login');
    }
    
    // For non-401 errors, just reject
    console.error('API request failed:', error.message);
    return Promise.reject(error);
  }
);

export default api;