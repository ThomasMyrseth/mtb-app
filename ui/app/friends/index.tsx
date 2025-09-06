import React, { useRef } from 'react';
import { FeedCard } from '@/components/ui/feedcard';
import { ScrollView, View } from 'react-native';
import { useFriendsFeedContext } from '@/app/context/friendsFeedContext';
import { Spinner } from '@/components/ui/spinner';
import { TopNavigationBar, TopNavigationBarRef } from '@/components/ui/navigationBar/topNavigationBar';
import { DynamicGradient } from '@/components/ui/gradient/DynamicGradient';
import { useDynamicGradient } from '@/hooks/useDynamicGradient';
import { Text } from '@/components/ui/text';
import { Heading } from '@/components/ui/heading';
import { VStack } from '@/components/ui/vstack';
import { Users } from 'lucide-react-native';

export default function FriendsPage() {
  const { myLatestPost, posts, loading } = useFriendsFeedContext();
  const topNavRef = useRef<TopNavigationBarRef>(null);
  const { scrollY, animatedScrollHandler } = useDynamicGradient();

  const handleUserInteraction = () => {
    topNavRef.current?.triggerHideShow();
  };

  if (loading) {
    return <Spinner className="absolute top-1/2 left-1/2" />;
  }

  // Empty state when user has no friends or friends have no posts
  const hasContent = myLatestPost || (posts && posts.length > 0);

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
            paddingBottom: hasContent ? 0 : 100, // Extra padding for empty state
          }}
          className=''
          removeClippedSubviews={true}
          maxToRenderPerBatch={3}
          initialNumToRender={2}
          windowSize={5}
          onScroll={animatedScrollHandler}
          scrollEventThrottle={16}
        >

          {/* Show user's latest post if available */}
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

          {/* Show friends' posts */}
          {posts && posts.length > 0 ? (
            posts.map((post) => (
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
            ))
          ) : (
            // Empty state when no friends' posts
            !myLatestPost && (
              <View className="flex-1 justify-center items-center px-8 mt-20">
                <VStack className="items-center gap-6 bg-white/10 backdrop-blur-sm rounded-xl p-8">
                  <Users size={64} color="white" opacity={0.7} />
                  <VStack className="items-center gap-3">
                    <Heading size="2xl" className="text-white text-center">
                      No Friends Posts Yet
                    </Heading>
                    <Text className="text-white/80 text-center leading-relaxed">
                      Follow other riders to see their posts here. Discover new trails and connect with the MTB community!
                    </Text>
                  </VStack>
                </VStack>
              </View>
            )
          )}
        </ScrollView>
      </View>
    </DynamicGradient>
  );
}