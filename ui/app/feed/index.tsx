import React, { useRef } from 'react';
import { FeedCard } from '@/components/ui/feedcard';
import { ScrollView, View } from 'react-native';
import { useFeedContext } from '@/app/context/feedContext';
import { Spinner } from '@/components/ui/spinner';
import { TopNavigationBar, TopNavigationBarRef } from '@/components/ui/navigationBar/topNavigationBar';
import { DynamicGradient } from '@/components/ui/gradient/DynamicGradient';
import { useDynamicGradient } from '@/hooks/useDynamicGradient';


export default function Home() {
  const { myLatestPost, posts, loading } = useFeedContext();
  const topNavRef = useRef<TopNavigationBarRef>(null);
  const { scrollY, animatedScrollHandler } = useDynamicGradient();

  const handleUserInteraction = () => {
    topNavRef.current?.triggerHideShow();
  };


  if (loading) {
    return <Spinner className="absolute top-1/2 left-1/2" />;
  }

  return (
    <DynamicGradient scrollY={scrollY} style={{ flex: 1 }}>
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
          removeClippedSubviews={true}
          maxToRenderPerBatch={3}
          initialNumToRender={2}
          windowSize={5}
          onScroll={animatedScrollHandler}
          scrollEventThrottle={16}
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
          speed={10}
          bestSpeed={myLatestPost.ride.top_speed}
          likes={myLatestPost.total_likes}
          rideData={myLatestPost.ride_data}
          trails={myLatestPost.trails}
          userId={myLatestPost.user.id}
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
            speed={10}
            bestSpeed={post.ride.top_speed}
            likes={post.total_likes}
            rideData={post.ride_data}
            trails={post.trails}
            userId={post.user.id}
        />
      ))}
        </ScrollView>
      </View>
    </DynamicGradient>);
}