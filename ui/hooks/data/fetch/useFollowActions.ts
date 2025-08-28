import { useState } from 'react';
import api from '@/api/axios/axios-api';

export const useFollowActions = () => {
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const followUser = async (userId: string) => {
    setLoading(true);
    setError(null);
    try {
      const res = await api.post('/follow/follow', { user_id: userId });
      return res.data;
    } catch (err: any) {
      console.error("Error following user: ", err);
      setError(err.message || 'Failed to follow user');
      throw err;
    } finally {
      setLoading(false);
    }
  };

  const unfollowUser = async (userId: string) => {
    setLoading(true);
    setError(null);
    try {
      const res = await api.delete('/follow/unfollow', { data: { user_id: userId } });
      return res.data;
    } catch (err: any) {
      console.error("Error unfollowing user: ", err);
      setError(err.message || 'Failed to unfollow user');
      throw err;
    } finally {
      setLoading(false);
    }
  };

  const removeFollower = async (followerId: string) => {
    setLoading(true);
    setError(null);
    try {
      const res = await api.delete(`/follow/followers/${followerId}`);
      return res.data;
    } catch (err: any) {
      console.error("Error removing follower: ", err);
      setError(err.message || 'Failed to remove follower');
      throw err;
    } finally {
      setLoading(false);
    }
  };

  return { 
    followUser, 
    unfollowUser, 
    removeFollower, 
    loading, 
    error 
  };
};