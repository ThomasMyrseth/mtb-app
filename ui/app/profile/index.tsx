import { View, Text } from "react-native";
import { Profile } from "@/components/ui/profilepage/profilePage";
import { ProfilePageProps } from "@/types/profilePage";
import { useUser } from "@/hooks/data/fetch/useUser";

export default function ProfilePage() {
  return (
    <View className="flex flex-col gap-4 pt-10">
      <Profile {...thomasMyrseth}/>
    </View>
  );
}


//dummy data for profile page
const thomasMyrseth: ProfilePageProps = {
  userId: "1",
  firstname: "Thomas",
  lastname: "Myrseth",
  profileImageUrl: "https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/profile-images//thomas-7.jpeg",
  bio: "Mountain biking enthusiast and adventure seeker. Join me on my rides!",
  location: "Oslo, Norway",
  ridesCount: 42,
  followersCount: 150,
  followingCount: 75,
  isCurrentUser: true,
  nationality: "Norwegian",
  myRides: [
    {
      id: '1',
      firstname: 'John',
      lastname: 'Doe',
      title: 'Morning Ride',
      description: 'A beautiful morning ride through the city.',
      profileImageUrl: 'https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/profile-images//portrett%202.JPG',
      imageUrls: ['https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/ride-images//mtb-1.jpeg', 'https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/ride-images//mtb-2.jpeg', 'https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/ride-images//mtb-3.jpeg'],
      location: 'City Park',
      speed: 25,
      bestSpeed: 30,
      likes: 10,
    },
    {
      id: '2',
      firstname: 'Jane',
      lastname: 'Smith',
      title: 'Evening Ride',
      description: 'An evening ride along the river.',
      profileImageUrl: 'https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/profile-images//thomas-7.jpeg',
      imageUrls: ['https://qcjodpeyjaeaivvjbujv.supabase.co/storage/v1/object/public/ride-images//mtb-4.jpeg'],
      location: 'River Walk',
      speed: 20,
      bestSpeed: 28,
      likes: 5,
    },
  ]
}
