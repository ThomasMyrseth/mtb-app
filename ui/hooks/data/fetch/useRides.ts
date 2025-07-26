import { useEffect, useState } from 'react';
import { Ride } from '@/app/types/ride';
import api from '@/api/axios/axios-api';
export const useRides = () => {
  const [rides, setRides] = useState<Ride[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const serverUrl = process.env.EXPO_PUBLIC_SERVER_URL || 'NO_URL_SET';

  useEffect(() => {
    const fetchRides = async () => {
      setLoading(true);
      try {
        const res = await api.get<Ride[]>('/ride/my-rides');
        setRides(res.data);
      } catch (err: any) {
          console.error(err);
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