import { useEffect, useState } from 'react';
import api from '@/api/axios/axios-api';

export const useFollowing = () => {
  const [following, setFollowing] = useState<string[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const serverUrl = process.env.EXPO_PUBLIC_SERVER_URL || 'NO_URL_SET';

  console.log("fetching following from db")
  useEffect(() => {
    const fetchFollowing = async () => {
      setLoading(true);
      try {
        const res = await api.get<string[]>('/user/following');
        setFollowing(res.data);
      } catch (err: any) {
          console.error("error fetching following: ", err);
          setError(err.message || 'Failed to fetch following for the user');
          setFollowing([]);
      } finally {
          setLoading(false);
      }
    };

    fetchFollowing();
  }, [serverUrl]);

  return { following, loading, error };
};