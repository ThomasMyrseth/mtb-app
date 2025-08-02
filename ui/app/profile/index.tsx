import { View, Text, ScrollView } from "react-native";
import { useUser } from "@/hooks/data/fetch/useUser";
import { useRides } from "@/hooks/data/fetch/useRides";
import { Spinner } from "@/components/ui/spinner";
import { LinearGradient } from "expo-linear-gradient";

import { FeedCard } from "@/components/ui/feedcard";
import { MyProfile } from "@/components/ui/myProfile";
import { Post } from "../../types/post";

export default function ProfilePage() {
  const {user, loading: userLoading, error: userError} = useUser();
  const {rides, loading: ridesLoading, error: ridesError} = useRides();

  if (userError) {
    return <Text>Error loading user: {userError}</Text>;
  }
  if (ridesError) {
    return <Text>Error loading rides: {ridesError}</Text>;
  }
  if (userLoading || ridesLoading) {
    return <Spinner className="absolute top-1/2 left-1/2" />;
  }


  // Calculate stats from rides data
  const totalRides = rides.length;
  const totalDistance = rides.reduce((sum, ride) => sum + (ride.ride.distance || 0), 0);
  const totalFollowers = user?.followers_count || 0;
  const totalFollowing = user?.following_count || 0;

  return (
    <LinearGradient
      colors={['#F1F0E9', '#41644A', '#0D4715', '#E9762B']}
      style={{ flex: 1 }}
      className=''
    >
      <ScrollView className="flex-1 pt-10">
        {/* Profile Section */}
        {user && (
          <MyProfile
            user={user}
            totalRides={totalRides}
            totalDistance={totalDistance}
            totalFollowers={totalFollowers}
            totalFollowing={totalFollowing}
          />
        )}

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
              profileImageUrl={ride.user.profile_image_url}
              imageUrls={ride.imageUrls}
              location={ride.ride.location}
              speed={ride.ride.distance / ride.ride.duration * 3.6}
              bestSpeed={ride.ride.top_speed}
              likes={ride.total_likes}
            />
          ))}
        </View>
      </ScrollView>
  </LinearGradient>)
  ;
}

