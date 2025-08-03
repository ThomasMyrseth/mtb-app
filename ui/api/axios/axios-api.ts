// app/api.ts
import axios, { AxiosInstance } from 'axios';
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
    return response;
  },
  async error => {
    const originalRequest = error.config;
    
    if (error.response?.status === 401 && !originalRequest._retry) {
      originalRequest._retry = true;
      
      try {
        const refreshToken = await SecureStore.getItemAsync('refreshToken');
        if (!refreshToken) {
          throw new Error('No refresh token available');
        }

        const refreshResponse = await axios.post(`${serverUrl}/auth/refresh`, {}, {
          headers: {
            'X-Refresh-Token': refreshToken
          }
        });

        if (refreshResponse.status === 200) {
          const newAccessToken = refreshResponse.data.access_token;
          const newRefreshToken = refreshResponse.data.refresh_token;
          
          await SecureStore.setItemAsync('accessToken', newAccessToken);
          if (newRefreshToken) {
            await SecureStore.setItemAsync('refreshToken', newRefreshToken);
          }
          
          originalRequest.headers['Authorization'] = `Bearer ${newAccessToken}`;
          return api(originalRequest);
        }
      } catch (refreshError) {
        console.error('Token refresh failed:', refreshError);
        await SecureStore.deleteItemAsync('accessToken');
        await SecureStore.deleteItemAsync('refreshToken');
        // Optionally redirect to login
      }
    }
    
    return Promise.reject(error);
  }
);

export default api;