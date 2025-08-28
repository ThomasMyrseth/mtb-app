import React, { useRef, useEffect, forwardRef, useImperativeHandle } from 'react';
import { ScrollView } from 'react-native';
import { useRouter } from 'expo-router';
import Animated, {
  useAnimatedStyle,
  useSharedValue,
  withTiming,
} from 'react-native-reanimated';

import { Text } from '../text';
import { Pressable } from '../pressable';
import { BlurView } from 'expo-blur';
import { usePageBuffer } from '../../PageBuffer';

export interface BottomNavigationBarRef {
  triggerHideShow: () => void;
}

export const BottomNavigationBar = forwardRef<BottomNavigationBarRef>((props, ref) => {
  const router = useRouter();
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
    
    // Set timer to show navigation after 3 seconds of inactivity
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
        translateY: withTiming(isNavVisible.value === 1 ? 0 : 100, { duration: 300 })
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
      className='absolute bottom-8 left-0 right-0 h-16 bg-transparent shadow-lg items-center justify-center'
    >
      <BlurView intensity={20} tint="dark" blurReductionFactor={6} className='m-4 rounded-full overflow-hidden w-2/3 '>
        <ScrollView
          horizontal
          showsHorizontalScrollIndicator={false}
          contentContainerStyle={{ alignItems: 'center', paddingHorizontal: 24 }}
          className="h-12"
        >
          <Pressable className="mx-4" onPress={() => setCurrentPage('feed')}>
            <Text className='text-white'>Home</Text>
          </Pressable>
          <Pressable className="mx-4" onPress={() => setCurrentPage('record')}>
            <Text className='text-white'>Record</Text>
          </Pressable>
          <Pressable className="mx-4" onPress={() => setCurrentPage('profile')}>
            <Text className='text-white'>Profile</Text>
          </Pressable>
          <Pressable className="mx-4" onPress={() => {router.push('/auth/login')}}>
            <Text className='text-white'>Settings</Text>
          </Pressable>
        </ScrollView>
      </BlurView>
    </Animated.View>
  );
});

BottomNavigationBar.displayName = 'BottomNavigationBar';