import React, { useState, useEffect } from 'react';
import { ScrollView, View, TouchableOpacity, Alert } from 'react-native';
import { VStack } from "../vstack";
import { HStack } from "../hstack";
import { Divider } from "../divider";
import { Avatar, AvatarImage, AvatarFallbackText } from "../avatar";
import { Text } from "../text";
import { Heading } from "../heading";
import { FeedCard } from "../feedcard";
import { Spinner } from "../spinner";
import { ArrowLeft, UserPlus, UserMinus } from "lucide-react-native";
import { usePageBufferContext } from "@/components/PageBuffer";
import { useUserContext } from "@/app/context/userContext";
import { useFollowActions } from "@/hooks/data/fetch/useFollowActions";
import { useFollowers } from "@/hooks/data/fetch/useFollowers";
import { useFollowing } from "@/hooks/data/fetch/useFollowing";
import api from '@/api/axios/axios-api';
import { User } from "@/types/user";
import { Post } from "@/types/post";

interface UserProfileProps {
  userId: string;
}

export function UserProfile({ userId }: UserProfileProps) {
  const [profileUser, setProfileUser] = useState<User | null>(null);
  const [userRides, setUserRides] = useState<Post[]>([]);
  const [loading, setLoading] = useState(true);
  const [isFollowing, setIsFollowing] = useState(false);
  const [followerCount, setFollowerCount] = useState(0);
  const [followingCount, setFollowingCount] = useState(0);
  
  const { user: currentUser } = useUserContext();
  const { setCurrentPage } = usePageBufferContext();
  const { followUser, unfollowUser, loading: followLoading } = useFollowActions();

  useEffect(() => {
    fetchUserData();
    checkFollowStatus();
    fetchFollowCounts();
  }, [userId]);

  const fetchUserData = async () => {
    try {
      setLoading(true);
      // Fetch user profile
      const userRes = await api.get(`/user/${userId}`);
      setProfileUser(userRes.data);
      
      // Fetch user's rides
      const ridesRes = await api.get(`/user/${userId}/rides`);
      setUserRides(ridesRes.data || []);
    } catch (error) {
      console.error('Error fetching user data:', error);
    } finally {
      setLoading(false);
    }
  };

  const checkFollowStatus = async () => {
    if (!currentUser) return;
    
    try {
      const res = await api.get('/follow/following');
      const following = res.data || [];
      const isFollowingUser = following.some((follow: any) => follow.user_id === userId);
      setIsFollowing(isFollowingUser);
    } catch (error) {
      console.error('Error checking follow status:', error);
    }
  };

  const fetchFollowCounts = async () => {
    try {
      const [followersRes, followingRes] = await Promise.all([
        api.get(`/follow/followers/${userId}`),
        api.get(`/follow/following/${userId}`)
      ]);
      
      setFollowerCount(followersRes.data?.length || 0);
      setFollowingCount(followingRes.data?.length || 0);
    } catch (error) {
      console.error('Error fetching follow counts:', error);
    }
  };

  const handleFollowToggle = async () => {
    if (!currentUser || followLoading) return;
    
    try {
      if (isFollowing) {
        await unfollowUser(userId);
        setIsFollowing(false);
        setFollowerCount(prev => prev - 1);
      } else {
        await followUser(userId);
        setIsFollowing(true);
        setFollowerCount(prev => prev + 1);
      }
    } catch (error) {
      Alert.alert('Error', 'Failed to update follow status');
      console.error('Follow action error:', error);
    }
  };

  const handleBack = () => {
    setCurrentPage('feed');
  };

  if (loading) {
    return (
      <View className="flex-1 justify-center items-center bg-gray-100">
        <Spinner size="large" />
      </View>
    );
  }

  if (!profileUser) {
    return (
      <View className="flex-1 justify-center items-center bg-gray-100">
        <Text>User not found</Text>
        <TouchableOpacity onPress={handleBack} className="mt-4 p-2">
          <Text className="text-blue-500">Go back</Text>
        </TouchableOpacity>
      </View>
    );
  }

  return (
    <ScrollView className="flex-1 bg-gray-100" showsVerticalScrollIndicator={false}>
      {/* Header with back button */}
      <View className="flex-row items-center p-4 pt-12 bg-white">
        <TouchableOpacity onPress={handleBack} className="p-2 mr-4">
          <ArrowLeft size={24} color="#000" />
        </TouchableOpacity>
        <Heading size="xl">Profile</Heading>
      </View>

      {/* Profile Info */}
      <View className="bg-white p-6 mb-4">
        <HStack className="items-center gap-6 mb-4">
          <Avatar size="xl">
            <AvatarFallbackText>
              {profileUser.firstname.charAt(0).toUpperCase()}{profileUser.lastname.charAt(0).toUpperCase()}
            </AvatarFallbackText>
            {profileUser.profile_image_url && <AvatarImage source={{ uri: profileUser.profile_image_url }} />}
          </Avatar>
          
          <VStack className="flex-1">
            <Heading size="2xl">{profileUser.firstname} {profileUser.lastname}</Heading>
            {profileUser.location && (
              <Text className="text-gray-600 mt-1">📍 {profileUser.location}</Text>
            )}
            {profileUser.nationality && (
              <Text className="text-gray-600">🌍 {profileUser.nationality}</Text>
            )}
          </VStack>
        </HStack>

        {/* Bio */}
        {profileUser.bio && (
          <Text className="mb-4 text-gray-800">{profileUser.bio}</Text>
        )}

        {/* Stats */}
        <HStack className="gap-6 mb-4">
          <Text className="font-medium">🚵‍♂️ {userRides.length} rides</Text>
          <Text className="font-medium">👥 {followerCount} followers</Text>
          <Text className="font-medium">➡️ {followingCount} following</Text>
        </HStack>

        {/* Follow Button */}
        {currentUser && currentUser.id !== userId && (
          <TouchableOpacity
            onPress={handleFollowToggle}
            disabled={followLoading}
            className={`flex-row items-center justify-center p-3 rounded-lg ${
              isFollowing 
                ? 'bg-gray-200' 
                : 'bg-blue-500'
            }`}
          >
            {followLoading ? (
              <Spinner size="small" />
            ) : (
              <>
                {isFollowing ? (
                  <UserMinus size={18} color="#666" />
                ) : (
                  <UserPlus size={18} color="white" />
                )}
                <Text className={`ml-2 font-medium ${
                  isFollowing ? 'text-gray-700' : 'text-white'
                }`}>
                  {isFollowing ? 'Unfollow' : 'Follow'}
                </Text>
              </>
            )}
          </TouchableOpacity>
        )}
      </View>

      {/* User's Rides */}
      <View className="px-2">
        {userRides.length > 0 ? (
          userRides.map((ride: Post) => (
            <FeedCard
              key={ride.ride.id}
              id={ride.ride.id}
              firstname={profileUser.firstname}
              lastname={profileUser.lastname}
              title={ride.ride.title}
              description={ride.ride.description}
              profileImageUrl={profileUser.profile_image_url || ''}
              imageUrls={ride.ride.imageUrls || []}
              location={ride.ride.location}
              speed={10}
              bestSpeed={ride.ride.top_speed}
              likes={ride.total_likes}
              rideData={ride.ride_data}
              trails={ride.trails}
              userId={profileUser.id}
            />
          ))
        ) : (
          <View className="bg-white p-8 rounded-lg mx-2 items-center">
            <Text className="text-gray-600">No rides recorded yet</Text>
          </View>
        )}
      </View>
    </ScrollView>
  );
}