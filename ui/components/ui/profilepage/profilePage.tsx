import { ProfilePageProps } from "@/types/profilePage";
import { FeedCard } from "../feedcard";

import { VStack } from "../vstack";
import { Divider } from "../divider";
import { Avatar, AvatarImage } from "../avatar";
import { Text } from "../text";
import { Heading } from "../heading";
import { HStack } from "../hstack";
import { ScrollView } from "react-native";
import { Ride } from "@/types/ride";


export function Profile(profile: ProfilePageProps) {
    const highestSpeedEver :number = profile.myRides?.reduce((max, ride) => {
        return Math.max(max, 10);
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
                    <AvatarFallbackText>
                        {profile.firstname.charAt(0).toUpperCase()}{profile.lastname.charAt(0).toUpperCase()}
                    </AvatarFallbackText>
                    {profile.profileImageUrl && <AvatarImage
                        source={{ uri: profile.profileImageUrl }}
                    />}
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
                profile.myRides.map((ride: Ride) => (
                    <FeedCard
                    key={ride.id}
                    title={ride.title}
                    description={ride.description}
                    imageUrls={ride.imageUrls || []}
                    profileImageUrl={profile.profileImageUrl}
                    firstname={profile.firstname}
                    lastname={profile.lastname}
                    location={profile.location || 'Unknown Location'}
                    speed={10}
                    bestSpeed={20}
                    likes={ride.likes}
                    id={ride.id}
                    rideData={[]}
                    trails={ride.trails}
                    userId={profile.id}
                    />
                ))
            ) : 
            <Text>No rider recorded yet</Text>
        }
      
    </ScrollView>
  );
}