import { ProfilePageProps } from "@/types/profilePage";
import { FeedCard } from "../feedcard";

import { VStack } from "../vstack";
import { Divider } from "../divider";
import { Avatar, AvatarFallbackText, AvatarImage } from "../avatar";
import { Image } from "../image";
import { Progress, ProgressFilledTrack } from "../progress";
import { Text } from "../text";
import { Heading } from "../heading";
import { Card } from "../card";
import { HStack } from "../hstack";
import { ScrollView, View } from "react-native";
import { Heart, LocateIcon } from "lucide-react-native";
import { PostProps } from "@/types/post";


export function Profile(profile: ProfilePageProps) {
    const highestSpeedEver :number = profile.myRides?.reduce((max, ride) => {
        return Math.max(max, ride.speed);
    }, 0) || 0;

  return (
    <ScrollView
      showsVerticalScrollIndicator={false}
      contentContainerStyle={{
        padding: 16,
        gap: 16,
      }}
      className="bg-red-100"
    >
        {/* Profile Header */}
        <VStack className="rounded-lg p-4 gap-4">
            <HStack className="items-center gap-6">
                <Avatar size="lg">
                    <AvatarImage
                        source={{ uri: profile.profileImageUrl }}
                    />
                </Avatar>
                <Heading size="3xl">{profile.firstname} {profile.lastname}</Heading>
            </HStack>

            <HStack className="gap-6">
                <Text>🚵‍♂️ {profile.ridesCount} rides</Text>
                <Text>👥 {profile.followersCount} followers</Text>
                <Text>➡️ {profile.followingCount} following</Text>
            </HStack>

            <Text>{profile.bio}</Text>
            <HStack className="gap-6">
                <Text>📍 {profile.location}</Text>
                <Text>🌍 {profile.nationality}</Text>
            </HStack>

            <VStack className="gap-2">
                <Text>Highest speed ever: {highestSpeedEver}km/h</Text>
                <Text>Recordholder: {}</Text>
            </VStack>
        </VStack>

        <Divider />

        {/* My Rides */}
        {profile.myRides && profile.myRides.length > 0 ? (
                profile.myRides.map((ride: PostProps) => (
                    <FeedCard
                    key={ride.id}
                    title={ride.title}
                    description={ride.description}
                    imageUrls={ride.imageUrls}
                    profileImageUrl={ride.profileImageUrl}
                    firstname={ride.firstname}
                    lastname={ride.lastname}
                    location={ride.location}
                    speed={ride.speed}
                    bestSpeed={ride.bestSpeed}
                    likes={ride.likes}
                    id={ride.id}
                    />
                ))
            ) : 
            <Text>No rider recorded yet</Text>
        }
      
    </ScrollView>
  );
}