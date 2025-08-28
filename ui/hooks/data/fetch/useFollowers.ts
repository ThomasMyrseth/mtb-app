import { useEffect, useState } from 'react';
import api from '@/api/axios/axios-api';
import { FollowersData } from '@/types/followers';
import { useUserContext } from '@/app/context/userContext';

export const useFollowers = () => {
  const { user } = useUserContext();
  const [followers, setFollowers] = useState<FollowersData>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  console.log("fetching followers from db")
  
  const fetchFollowers = async () => {
    // Only fetch if user is authenticated
    if (!user) {
      setFollowers([]);
      setLoading(false);
      setError(null);
      return;
    }

    setLoading(true);
    setError(null);
    try {
      const res = await api.get<FollowersData>('/follow/followers');
      setFollowers(res.data || []);
    } catch (err: any) {
        console.error("error fetching followers: ", err);
        setError(err.message || 'Failed to fetch followers for the user');
        setFollowers([]);
    } finally {
        setLoading(false);
    }
  };

  useEffect(() => {
    fetchFollowers();
  }, [user]); // Re-fetch when user changes

  return { followers, loading, error, refetch: fetchFollowers };
};