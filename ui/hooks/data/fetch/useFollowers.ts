import { useEffect, useState } from 'react';
import api from '@/api/axios/axios-api';

export const useFollowers = () => {
  const [followers, setFollowers] = useState<string[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const serverUrl = process.env.EXPO_PUBLIC_SERVER_URL || 'NO_URL_SET';

  console.log("fetching followers from db")
  useEffect(() => {
    const fetchFollowing = async () => {
      setLoading(true);
      try {
        const res = await api.get<string[]>('/user/followers');
        setFollowers(res.data);
      } catch (err: any) {
          console.error("error fetching followers: ", err);
          setError(err.message || 'Failed to fetch followers for the user');
          setFollowers([]);
      } finally {
          setLoading(false);
      }
    };

    fetchFollowing();
  }, [serverUrl]);

  return { followers, loading, error };
};