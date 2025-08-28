import { useEffect, useState } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { User } from '@/types/user';
import api from '@/api/axios/axios-api';

export const useUser = () => {
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  console.log("fetching user from asyncstarorage, then db")
  useEffect(() => {
    const fetchUser = async () => {
      setLoading(true);
      try {
        //try to get user from async storage first
        const storedUser = await AsyncStorage.getItem('user');
        if (storedUser) {
          console.log("found user in async", JSON.parse(storedUser));
          setUser(JSON.parse(storedUser));
          setLoading(false);
          return;
        }

        const res = await api.get<User>('/user/me');
        console.log("fetched user from db: ", res.data)

        setUser(res.data);
        AsyncStorage.setItem('user', JSON.stringify(res.data)); // Store user in AsyncStorage
      } catch (err: any) {
        console.error(err);
        setError(err.message || 'Failed to fetch user');
        setUser(null);
      } finally {
        setLoading(false);
      }
    };

    fetchUser();
  }, []);

  return { user, loading, error };
};