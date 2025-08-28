import { useEffect, useState } from 'react';
import api from '@/api/axios/axios-api';
import { FollowersData, FollowingData } from '@/types/followers';

export const useUserFollows = (userId: string | null) => {
  const [followers, setFollowers] = useState<FollowersData>([]);
  const [following, setFollowing] = useState<FollowingData>([]);
  const [loadingFollowers, setLoadingFollowers] = useState(false);
  const [loadingFollowing, setLoadingFollowing] = useState(false);
  const [errorFollowers, setErrorFollowers] = useState<string | null>(null);
  const [errorFollowing, setErrorFollowing] = useState<string | null>(null);

  const fetchFollowers = async (targetUserId: string) => {
    setLoadingFollowers(true);
    setErrorFollowers(null);
    try {
      const res = await api.get<FollowersData>(`/follow/followers/${targetUserId}`);
      setFollowers(res.data || []);
    } catch (err: any) {
      console.error("Error fetching user followers: ", err);
      setErrorFollowers(err.message || 'Failed to fetch user followers');
      setFollowers([]);
    } finally {
      setLoadingFollowers(false);
    }
  };

  const fetchFollowing = async (targetUserId: string) => {
    setLoadingFollowing(true);
    setErrorFollowing(null);
    try {
      const res = await api.get<FollowingData>(`/follow/following/${targetUserId}`);
      setFollowing(res.data || []);
    } catch (err: any) {
      console.error("Error fetching user following: ", err);
      setErrorFollowing(err.message || 'Failed to fetch user following');
      setFollowing([]);
    } finally {
      setLoadingFollowing(false);
    }
  };

  useEffect(() => {
    if (userId) {
      fetchFollowers(userId);
      fetchFollowing(userId);
    } else {
      setFollowers([]);
      setFollowing([]);
      setLoadingFollowers(false);
      setLoadingFollowing(false);
    }
  }, [userId]);

  const refetchFollowers = () => {
    if (userId) fetchFollowers(userId);
  };

  const refetchFollowing = () => {
    if (userId) fetchFollowing(userId);
  };

  return {
    followers,
    following,
    loadingFollowers,
    loadingFollowing,
    errorFollowers,
    errorFollowing,
    refetchFollowers,
    refetchFollowing
  };
};