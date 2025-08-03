import React, { useRef } from 'react';
import { FeedCard } from '@/components/ui/feedcard';
import { ScrollView, View } from 'react-native';
import { useFeed } from '@/hooks/data/fetch/useFeed';
import { LinearGradient } from 'expo-linear-gradient';
import { Spinner } from '@/components/ui/spinner';
import { TopNavigationBar, TopNavigationBarRef } from '@/components/ui/navigationBar/topNavigationBar';


export default function Home() {
  const { myLatestPost, posts, loading } = useFeed();
  const topNavRef = useRef<TopNavigationBarRef>(null);

  console.log('myLatestPost', myLatestPost?.ride_data);

  const handleUserInteraction = () => {
    topNavRef.current?.triggerHideShow();
  };


  if (loading) {
    return <Spinner className="absolute top-1/2 left-1/2" />;
  }

  return (
    <LinearGradient
      colors={['#F1F0E9', '#41644A', '#0D4715', '#E9762B']}
      style={{ flex: 1 }}
      className=''
    >
      <View onTouchStart={handleUserInteraction} style={{ flex: 1 }}>
        {/* Top Navigation Bar */}
        <TopNavigationBar ref={topNavRef} />
        
        <ScrollView
          showsVerticalScrollIndicator={false}
          contentContainerStyle={{
            gap: 8,
            paddingTop: 80, // Add padding to account for top navigation
          }}
          className=''
        >

      {myLatestPost && (
        <FeedCard
          id={myLatestPost.ride.id}
          firstname={myLatestPost.user.firstname}
          lastname={myLatestPost.user.lastname}
          title={myLatestPost.ride.title}
          description={myLatestPost.ride.description}
          profileImageUrl={myLatestPost.user.profile_image_url || ''}
          imageUrls={myLatestPost.ride.imageUrls || []}
          location={myLatestPost.ride.location}
          speed={myLatestPost.ride.distance / myLatestPost.ride.duration * 3.6}
          bestSpeed={myLatestPost.ride.top_speed}
          likes={myLatestPost.total_likes}
          rideData={myLatestPost.ride_data} 
        />
      )}

      {posts.map((post) => (
        <FeedCard
            key={post.ride.id}
            id={post.ride.id}
            firstname={post.user.firstname}
            lastname={post.user.lastname}
            title={post.ride.title}
            description={post.ride.description}
            profileImageUrl={post.user.profile_image_url || ''}
            imageUrls={post.ride.imageUrls || []}
            location={post.ride.location}
            speed={post.ride.distance / post.ride.duration * 3.6}
            bestSpeed={post.ride.top_speed}
            likes={post.total_likes}
            rideData={post.ride_data}
        />
      ))}
        </ScrollView>
      </View>
    </LinearGradient>);
}