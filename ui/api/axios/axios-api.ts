// app/api.ts
import axios, { AxiosInstance } from 'axios';
import * as SecureStore from 'expo-secure-store';

const serverUrl = process.env.EXPO_PUBLIC_SERVER_URL!;
const api: AxiosInstance = axios.create({
  baseURL: serverUrl,
  headers: { 'Content-Type': 'application/json' },
});

// 1) Attach bearer token on every request
api.interceptors.request.use(async config => {
  const token = await SecureStore.getItemAsync('accessToken');
  if (token) config.headers!['Authorization'] = `Bearer ${token}`;
  return config;
});

// 2) Persist rotated tokens on every response
api.interceptors.response.use(response => {
  const newToken = response.headers['x-new-access-token'];
  if (newToken) SecureStore.setItemAsync('accessToken', newToken);
  return response;
}, error => {
  return Promise.reject(error);
});

export default api;