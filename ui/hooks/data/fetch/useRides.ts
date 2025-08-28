import { useEffect, useState } from 'react';
import api from '@/api/axios/axios-api';
import { Post } from '@/types/post';

export const useRides = () => {
  const [rides, setRides] = useState<Post[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const serverUrl = process.env.EXPO_PUBLIC_SERVER_URL || 'NO_URL_SET';

  console.log("fetching rides from db")
  useEffect(() => {
    const fetchRides = async () => {
      setLoading(true);
      try {
        const res = await api.get<Post[]>('/ride/my-rides');
        console.log("found rides: ", res.data)
        setRides(res.data);
      } catch (err: any) {
          console.error("error fetching rides: ", err);
          setError(err.message || 'Failed to fetch rides for the user');
          setRides([]);
      } finally {
          setLoading(false);
      }
    };

    fetchRides();
  }, [serverUrl]);

  return { rides, loading, error };
};