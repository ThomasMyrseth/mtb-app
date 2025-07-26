import { View, Text } from "react-native";
import { Profile } from "@/components/ui/profilepage/profilePage";
import { ProfilePageProps } from "@/types/profilePage";
import { useUser } from "@/hooks/data/fetch/useUser";
import { useRides } from "@/hooks/data/fetch/useRides";
import { User } from "../types/user";
import { Ride } from "../types/ride";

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
    return <Text>Loading...</Text>;
  }
  
  const profile = buildProfilePageProps(user as User, rides as Ride[]);
  console.log("Profile Page Props:", profile);

  return (
    <View className="flex flex-col gap-4 pt-10">
      <Profile {...profile}/>
    </View>
  );
}

function buildProfilePageProps(user: User, rides: Ride[]): ProfilePageProps {
  return {
    userId: user.id,
    firstname: user.firstname,
    lastname: user.lastname,
    profileImageUrl: user.profile_image_url || "",
    bio: user.bio || "No bio available",
    location: user.location || "Unknown",
    ridesCount: rides.length,
    followersCount: user.followers_count || 0,
    followingCount: user.following_count || 0,
    isCurrentUser: true, // Assuming this is the current

    myRides: rides,
  }
}


// //dummy data for profile page
// const thomasMyrseth: ProfilePageProps = {
//   userId: "1",
//   firstname: "Thomas",
//   lastname: "Myrseth",
//   profileImageUrl: "https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/profile-images//thomas-7.jpeg",
//   bio: "Mountain biking enthusiast and adventure seeker. Join me on my rides!",
//   location: "Oslo, Norway",
//   ridesCount: 42,
//   followersCount: 150,
//   followingCount: 75,
//   isCurrentUser: true,
//   nationality: "Norwegian",
//   myRides: [
//     {
//       id: '1',
//       title: 'Morning Ride',
//       description: 'A beautiful morning ride through the city.',
//       profileImageUrl: 'https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/profile-images//portrett%202.JPG',
//       imageUrls: ['https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/ride-images//mtb-1.jpeg', 'https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/ride-images//mtb-2.jpeg', 'https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/ride-images//mtb-3.jpeg'],
//       location: 'City Park',
//       speed: 25,
//       bestSpeed: 30,
//       likes: 10,
//     },
//     {
//       id: '2',
//       title: 'Evening Ride',
//       description: 'An evening ride along the river.',
//       profileImageUrl: 'https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/profile-images//thomas-7.jpeg',
//       imageUrls: ['https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/ride-images//mtb-4.jpeg'],
//       location: 'River Walk',
//       speed: 20,
//       bestSpeed: 28,
//       likes: 5,
//     },
//   ]
// }
