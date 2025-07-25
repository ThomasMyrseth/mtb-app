import { useEffect, useState } from 'react';
import axios from 'axios';
import { getItemAsync } from 'expo-secure-store'; // Make sure you're importing this if using Expo

type User = {
  email: string;
};

export const useUser = () => {
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const serverUrl = process.env.SERVER_URL || 'http://localhost:8080';

  useEffect(() => {
    const fetchUser = async () => {
      setLoading(true);
      try {
        const token = await getItemAsync('access_token'); // SecureStore from expo
        if (!token) throw new Error('No token found');

        const res = await axios.get(`${serverUrl}/user/me`, {
          headers: {
            Authorization: `Bearer ${token}`,
            'Content-Type': 'application/json',
          },
        });

        setUser(res.data);
      } catch (err: any) {
        console.error(err);
        setError(err.message || 'Failed to fetch user');
        setUser(null);
      } finally {
        setLoading(false);
      }
    };

    fetchUser();
  }, [serverUrl]);

  return { user, loading, error };
};