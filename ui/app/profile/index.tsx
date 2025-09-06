import { View, Text, ScrollView } from "react-native";
import { useUserContext } from "@/app/context/userContext";
import { useRidesContext } from "@/app/context/ridesContext";
import { useFollowersContext } from "@/app/context/followersContext";
import { Spinner } from "@/components/ui/spinner";

import { FeedCard } from "@/components/ui/feedcard";
import { MyProfile } from "@/components/ui/myProfile";
import { DynamicGradient } from '@/components/ui/gradient/DynamicGradient';
import { useDynamicGradient } from '@/hooks/useDynamicGradient';
import { Post } from "../../types/post";
import { SyncLocalDBToCloud } from "@/components/ui/syncLocalDBToCloud";
import { getTotalDistance } from "@/components/ui/feedcard/calculateSpeed";

export default function ProfilePage() {
  const {user, loading: userLoading, error: userError} = useUserContext();
  const {rides, loading: ridesLoading, error: ridesError} = useRidesContext();
  const {followerCount, followingCount, loadingFollowers, loadingFollowing} = useFollowersContext();
  const { scrollY, animatedScrollHandler } = useDynamicGradient();

  if (userError || !user) {
    return <Text>Error loading user: {userError}</Text>;
  }
  if (ridesError || !rides) {
    return <Text>Error loading rides: {ridesError}</Text>;
  }
  if (userLoading || ridesLoading || loadingFollowers || loadingFollowing) {
    console.log("userloading", userLoading, " ridesLoading", ridesLoading, " followersLoading", loadingFollowers, loadingFollowing)
    return <Spinner className="absolute top-1/2 left-1/2" />;
  }


  // Calculate stats from rides data
  const totalRides = rides.length;
  const totalDistance = Math.round(rides.map(ride => getTotalDistance(ride.ride_data)).reduce((a, b) => a + b, 0)/1000*10)/10

  return (
    <DynamicGradient scrollY={scrollY} style={{ flex: 1 }}>
      <ScrollView 
        className="flex-1 pt-10"
        onScroll={animatedScrollHandler}
        scrollEventThrottle={16}
      >
        {/* Profile Section */}
        {user && (
          <MyProfile
            user={user}
            totalRides={totalRides}
            totalDistance={totalDistance}
            totalFollowers={followerCount}
            totalFollowing={followingCount}
            rides={rides}
          />
        )}

        <SyncLocalDBToCloud />

        {/* User's Rides */}
        <View className="flex flex-col gap-4">
          {rides.map((ride: Post) => (
            <FeedCard
              key={ride.ride.id}
              id={ride.ride.id}
              firstname={ride.user.firstname}
              lastname={ride.user.lastname}
              title={ride.ride.title}
              description={ride.ride.description}
              profileImageUrl={ride.user.profile_image_url || ''}
              imageUrls={ride.ride.imageUrls || []}
              location={ride.ride.location}
              speed={10}
              bestSpeed={ride.ride.top_speed}
              likes={ride.total_likes}
              rideData={ride.ride_data}
              trails={ride.trails}
              userId={ride.user.id}
            />
          ))}
        </View>
      </ScrollView>
  </DynamicGradient>)
  ;
}

