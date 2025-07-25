import { FeedCard } from '@/components/ui/feedcard';
import { ScrollView, View } from 'react-native';
import { PostProps } from '@/types/post';
import { useRouter } from 'expo-router';
import { Button, ButtonText } from '@/components/ui/button';
import { LinearGradient } from 'expo-linear-gradient';

//make dummy data
const dummyFeedData: PostProps[] = [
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
{
    id: '3',
    firstname: 'Bon',
    lastname: 'Smith',
    title: 'Evening Ride',
    description: 'An evening ride along the river.',
    profileImageUrl: '',
    imageUrls: [''],
    location: 'River Walk',
    speed: 20,
    bestSpeed: 28,
    likes: 60000,
  },
];


export default function Home() {

  return (
    <LinearGradient
      colors={['#F1F0E9', '#41644A', '#0D4715', '#E9762B']}
      style={{ flex: 1 }}
      className=''
    >
    <ScrollView
      showsVerticalScrollIndicator={false}
       contentContainerStyle={{
                        gap: 8, // adjust as needed
        }}
        className=''
    >
      {dummyFeedData.map((feed) => (
        <FeedCard
            key={feed.id}   
            id={feed.id}
            firstname={feed.firstname}
            lastname={feed.lastname}
            title={feed.title}
            description={feed.description}
            profileImageUrl={feed.profileImageUrl}
            imageUrls={feed.imageUrls}
            location={feed.location}
            speed={feed.speed}
            bestSpeed={feed.bestSpeed}
            likes={feed.likes}
        />
      ))}
    </ScrollView>
  </LinearGradient>);
}