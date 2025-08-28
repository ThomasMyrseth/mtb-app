import { VStack } from "../vstack";
import { HStack } from "../hstack";
import { Divider } from "../divider";
import { Avatar, AvatarFallbackText, AvatarImage } from "../avatar";
import { Text } from "../text";
import { Heading } from "../heading";
import { BlurView } from 'expo-blur';
import { View } from "react-native";
import { MapPin, Calendar, Trophy } from "lucide-react-native";
import { User } from "@/types/user";
import { Post } from "@/types/post";

interface MyProfileProps {
  user: User;
  totalRides?: number;
  totalDistance?: number;
  totalFollowers?: number;
  totalFollowing?: number;
  rides: Post[];
}

export function MyProfile({
  user,
  totalRides = 0,
  totalDistance = 0,
  totalFollowers = 0,
  totalFollowing = 0,
  rides,
}: MyProfileProps) {
  const memberSince = new Date(user.created_at).toLocaleDateString('en-US', {
    month: 'long',
    year: 'numeric'
  });

  const streak :number = getDailyStreak(rides)

  return (
    <BlurView
      intensity={70}
      tint="default"
      blurReductionFactor={6}
      className="m-4 p-6 rounded-xl overflow-hidden"
    >
      <VStack className="items-center gap-4 w-full">
        
        {/* Profile Header */}
        <Avatar size="2xl">
          <AvatarFallbackText>
            {user.firstname.charAt(0).toUpperCase()}{user.lastname.charAt(0).toUpperCase()}
          </AvatarFallbackText>
          {user.profile_image_url && <AvatarImage source={{ uri: user.profile_image_url }} />}
        </Avatar>

        <VStack className="items-center gap-1">
          <Heading size="2xl" className="font-bold text-center">
            {user.firstname} {user.lastname}
          </Heading>
          
          {user.bio && (
            <Text className="text-sm text-gray-300 text-center max-w-xs">
              {user.bio}
            </Text>
          )}
        </VStack>

        {/* Location and Member Since */}
        <VStack className="items-center gap-2">
          {user.location && (
            <HStack className="items-center gap-2">
              <MapPin size={16} color="#9CA3AF" />
              <Text className="text-sm text-gray-300">{user.location}</Text>
            </HStack>
          )}
          
          <HStack className="items-center gap-2">
            <Calendar size={16} color="#9CA3AF" />
            <Text className="text-sm text-gray-300">Member since {memberSince}</Text>
          </HStack>

          {user.nationality && (
            <Text className="text-sm text-gray-300">{user.nationality}</Text>
          )}
        </VStack>

        <Divider className="my-2" />

        {/* Stats Section */}
        <HStack className="justify-around w-full">
          <VStack className="items-center gap-1">
            <Heading size="lg" className="font-bold">{totalRides}</Heading>
            <Text className="text-xs text-gray-400">Rides</Text>
          </VStack>
          
          <View className="w-px h-8 bg-gray-600" />
          
          <VStack className="items-center gap-1">
            <Heading size="lg" className="font-bold">
              {totalDistance > 1000 
                ? `${(totalDistance / 1000).toFixed(1)}k` 
                : totalDistance
              }
            </Heading>
            <Text className="text-xs text-gray-400">
              km
            </Text>
          </VStack>
          
          <View className="w-px h-8 bg-gray-600" />
          
          <VStack className="items-center gap-1">
            <Heading size="lg" className="font-bold">{totalFollowers}</Heading>
            <Text className="text-xs text-gray-400">Followers</Text>
          </VStack>
          
          <View className="w-px h-8 bg-gray-600" />
          
          <VStack className="items-center gap-1">
            <Heading size="lg" className="font-bold">{totalFollowing}</Heading>
            <Text className="text-xs text-gray-400">Following</Text>
          </VStack>
        </HStack>

        {/* Achievement Badge */}
        {totalRides >= 10 && (
          <>
            <Divider className="my-2" />

            <HStack className="items-center gap-2">
              <VStack className={`items-center gap-1`}>
                <Heading size="lg" className={`font-bold ${streak > 7 ? 'text-yellow-500' : streak > 4 ? 'text-green-500' : 'text-red-500'}`}>{streak}</Heading>
                <Text className={`text-xs ${streak > 7 ? 'text-yellow-500' : streak > 4 ? 'text-green-500' : 'text-red-500'}`}>Streak</Text>
              </VStack>
            </HStack>
          </>
        )}

      </VStack>
    </BlurView>
  );
}


//get number of days ridden in a row
function getDailyStreak(rides :Post[]) :number {
  const today :number = Date.now();

  const rodeToday :boolean = rides.some(ride => ride.ride.ended_at && new Date(ride.ride.ended_at).toDateString() === new Date(today).toDateString());

  if (!rodeToday) {
    return 0;
  }

  const streak :number = rides.reduce((acc, ride) => {
    const rideDate = new Date(ride.ride.ended_at).toDateString();
    if (rideDate === new Date(today - acc * 24 * 60 * 60 * 1000).toDateString()) {
      return acc + 1;
    }
    return acc;
  }, 1);

  return streak;
}