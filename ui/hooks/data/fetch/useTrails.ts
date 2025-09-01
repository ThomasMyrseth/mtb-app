import { useEffect, useState } from 'react';
import { TrailService, Trail } from '@/api/services/trailService';
import { useUserContext } from '@/app/context/userContext';

export const useTrails = () => {
  const { user } = useUserContext();
  const [trails, setTrails] = useState<Trail[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const serverUrl = process.env.EXPO_PUBLIC_SERVER_URL || 'NO_URL_SET';

  const fetchTrails = async () => {
    // Only fetch if user is authenticated
    if (!user) {
      setTrails([]);
      setLoading(false);
      setError(null);
      return;
    }

    setLoading(true);
    setError(null);
    try {
      const response = await TrailService.getTrails({ limit: 1000 });
      
      if (response.success) {
        setTrails(response.trails);
      } else {
        setError('Failed to fetch trails');
        setTrails([]);
      }
    } catch (err: any) {
      console.error(err);
      setError(err.message || 'Failed to fetch trails');
      setTrails([]);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchTrails();
  }, [user, serverUrl]); // Re-fetch when user changes

  console.log(`found ${trails.length} trails`);

  return { trails, loading, error, refetch: fetchTrails };
};