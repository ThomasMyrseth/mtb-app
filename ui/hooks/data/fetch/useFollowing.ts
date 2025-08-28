import { useEffect, useState } from 'react';
import api from '@/api/axios/axios-api';
import { FollowingData } from '@/types/followers';
import { useUserContext } from '@/app/context/userContext';

export const useFollowing = () => {
  const { user } = useUserContext();
  const [following, setFollowing] = useState<FollowingData>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  console.log("fetching following from db")
  
  const fetchFollowing = async () => {
    // Only fetch if user is authenticated
    if (!user) {
      setFollowing([]);
      setLoading(false);
      setError(null);
      return;
    }

    setLoading(true);
    setError(null);
    try {
      const res = await api.get<FollowingData>('/follow/following');
      setFollowing(res.data || []);
    } catch (err: any) {
        console.error("error fetching following: ", err);
        setError(err.message || 'Failed to fetch following for the user');
        setFollowing([]);
    } finally {
        setLoading(false);
    }
  };

  useEffect(() => {
    fetchFollowing();
  }, [user]); // Re-fetch when user changes

  return { following, loading, error, refetch: fetchFollowing };
};