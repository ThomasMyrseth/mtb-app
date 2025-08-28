import React, { useRef, useEffect, forwardRef, useImperativeHandle } from 'react';
import { ScrollView } from 'react-native';
import Animated, {
  useAnimatedStyle,
  useSharedValue,
  withTiming,
} from 'react-native-reanimated';

import { Text } from '../text';
import { Pressable } from '../pressable';
import { BlurView } from 'expo-blur';
import { usePageBuffer } from '../../PageBuffer';

export interface TopNavigationBarRef {
  triggerHideShow: () => void;
}

export const TopNavigationBar = forwardRef<TopNavigationBarRef>((props, ref) => {
  const { setCurrentPage } = usePageBuffer();
  const isNavVisible = useSharedValue(1);
  const timeoutRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  const showNavigation = () => {
    isNavVisible.value = withTiming(1, { duration: 300 });
  };

  const hideNavigation = () => {
    isNavVisible.value = withTiming(0, { duration: 300 });
  };

  const triggerHideShow = () => {
    // Clear any existing timeout
    if (timeoutRef.current) {
      clearTimeout(timeoutRef.current);
    }
    
    // Hide navigation immediately when user interacts
    hideNavigation();
    
    // Set timer to show navigation after 1.5 seconds of inactivity
    timeoutRef.current = setTimeout(() => {
      showNavigation();
    }, 1000);
  };

  useImperativeHandle(ref, () => ({
    triggerHideShow,
  }));

  const animatedNavStyle = useAnimatedStyle(() => ({
    opacity: isNavVisible.value,
    transform: [
      {
        translateY: withTiming(isNavVisible.value === 1 ? 0 : -100, { duration: 300 })
      }
    ],
  }));

  useEffect(() => {
    // Start with navigation visible
    showNavigation();
    
    return () => {
      if (timeoutRef.current) {
        clearTimeout(timeoutRef.current);
      }
    };
  }, []);

  return (
    <Animated.View 
      style={animatedNavStyle}
      className='absolute top-16 left-0 right-0 h-16 bg-transparent shadow-lg items-center justify-center z-10'
    >
      <BlurView 
        intensity={20} 
        tint="dark" 
        blurReductionFactor={6} 
        className='m-4 rounded-full overflow-hidden w-2/3'
      >
        <ScrollView
          horizontal
          showsHorizontalScrollIndicator={false}
          contentContainerStyle={{ 
            alignItems: 'center', 
            paddingHorizontal: 24,
            justifyContent: 'center'
          }}
          className="h-12"
        >
          <Pressable 
            className="mx-4" 
            onPress={() => setCurrentPage('feed')}
          >
            <Text className='text-white font-semibold'>Feed</Text>
          </Pressable>
          
          {/* <Pressable 
            className="mx-4" 
            onPress={() => {router.push('/leaders')}}
          >
            <Text className='text-white font-semibold'>Leaders</Text>
          </Pressable>
          
          <Pressable 
            className="mx-4" 
            onPress={() => {router.push('/friends')}}
          >
            <Text className='text-white font-semibold'>Friends</Text>
          </Pressable> */}

          <Pressable 
            className="mx-4" 
            onPress={() => setCurrentPage('heatmap')}
          >
            <Text className='text-white font-semibold'>Heatmap</Text>
          </Pressable>
          
        </ScrollView>
      </BlurView>
    </Animated.View>
  );
});

TopNavigationBar.displayName = 'TopNavigationBar';