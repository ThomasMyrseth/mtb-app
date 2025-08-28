import { useEffect, useState } from 'react';
import api from '@/api/axios/axios-api';
import { GroupedRidesRecord } from '@/types/rideData';
import { useUserContext } from '@/app/context/userContext';


export const useAllRidesEver = () => {
  const { user } = useUserContext();
  const [rides, setRides] = useState<GroupedRidesRecord>([]); // [ride1 [point1, point2], ride2 [point1, point2]]
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const serverUrl = process.env.EXPO_PUBLIC_SERVER_URL || 'NO_URL_SET';

  const fetchRides = async () => {
    // Only fetch if user is authenticated
    if (!user) {
      setRides([]);
      setLoading(false);
      setError(null);
      return;
    }

    setLoading(true);
    setError(null);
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

  useEffect(() => {
    fetchRides();
  }, [user, serverUrl]); // Re-fetch when user changes

  return { rides, loading, error, refetch: fetchRides };
};