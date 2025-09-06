import { useState } from 'react';
import api from '@/api/axios/axios-api';

export interface LikeData {
  id: string;
  ride_id: string;
  liked_by: string;
  created_at?: string;
}

export const useLikeActions = () => {
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const likePost = async (rideId: string) => {
    setLoading(true);
    setError(null);
    try {
      const res = await api.post('/likes/', { ride_id: rideId });
      return res.data;
    } catch (err: any) {
      console.error("Error liking post: ", err);
      setError(err.message || 'Failed to like post');
      throw err;
    } finally {
      setLoading(false);
    }
  };

  const unlikePost = async (rideId: string) => {
    setLoading(true);
    setError(null);
    try {
      const res = await api.delete('/likes/', { data: { ride_id: rideId } });
      return res.data;
    } catch (err: any) {
      console.error("Error unliking post: ", err);
      setError(err.message || 'Failed to unlike post');
      throw err;
    } finally {
      setLoading(false);
    }
  };

  const toggleLike = async (rideId: string, currentlyLiked: boolean) => {
    if (currentlyLiked) {
      return await unlikePost(rideId);
    } else {
      return await likePost(rideId);
    }
  };

  const getLikes = async (rideId: string): Promise<LikeData[]> => {
    setLoading(true);
    setError(null);
    try {
      const res = await api.get(`/likes/${rideId}`);
      return res.data || [];
    } catch (err: any) {
      console.error("Error getting likes: ", err);
      setError(err.message || 'Failed to get likes');
      throw err;
    } finally {
      setLoading(false);
    }
  };

  const checkLikeStatus = async (rideId: string, userId: string): Promise<boolean> => {
    try {
      const likes = await getLikes(rideId);
      return likes.some(like => like.liked_by === userId);
    } catch (err: any) {
      console.error("Error checking like status: ", err);
      return false;
    }
  };

  return { 
    likePost, 
    unlikePost,
    toggleLike,
    getLikes, 
    checkLikeStatus,
    loading, 
    error 
  };
};