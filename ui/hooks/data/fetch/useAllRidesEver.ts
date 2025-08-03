import { useEffect, useState } from 'react';
import api from '@/api/axios/axios-api';
import { GroupedRidesRecord } from '@/types/rideData';


export const useAllRidesEver = () => {
  const [rides, setRides] = useState<GroupedRidesRecord>([]); // [ride1 [point1, point2], ride2 [point1, point2]]
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const serverUrl = process.env.EXPO_PUBLIC_SERVER_URL || 'NO_URL_SET';

  useEffect(() => {
    const fetchRides = async () => {
      setLoading(true);
      try {
        const res = await api.get<GroupedRidesRecord>('/ride/all-rides');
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