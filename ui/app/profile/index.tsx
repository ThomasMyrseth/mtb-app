import { View, Text } from "react-native";
import { Profile } from "@/components/ui/profilepage/profilePage";
import { ProfilePageProps } from "@/types/profilePage";
import { useUser } from "@/hooks/data/fetch/useUser";
import { useRides } from "@/hooks/data/fetch/useRides";
import { User } from "../types/user";
import { Ride } from "../types/ride";
import { Spinner } from "@/components/ui/spinner";

import { FeedCard } from "@/components/ui/feedcard";
import { Post } from "../types/post";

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


  return (
    <View className="flex flex-col gap-4 pt-10">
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
  );
}

