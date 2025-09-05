import React, { forwardRef } from 'react';
import { ScrollView, View } from 'react-native';

import { Text } from '../text';
import { Pressable } from '../pressable';
import { BlurView } from 'expo-blur';
import { usePageBuffer } from '../../PageBuffer';

export interface BottomNavigationBarRef {
  triggerHideShow: () => void;
}

export const BottomNavigationBar = forwardRef<BottomNavigationBarRef>((props, ref) => {
  const { setCurrentPage } = usePageBuffer();

  return (
    <View 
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
          <Pressable className="mx-4" onPress={() => setCurrentPage('trails')}>
            <Text className='text-white'>Trails</Text>
          </Pressable>
          <Pressable className="mx-4" onPress={() => setCurrentPage('profile')}>
            <Text className='text-white'>Profile</Text>
          </Pressable>
          <Pressable className="mx-4" onPress={() => setCurrentPage('auth/login')}>
            <Text className='text-white'>Login</Text>
          </Pressable>
        </ScrollView>
      </BlurView>
    </View>
  );
});

BottomNavigationBar.displayName = 'BottomNavigationBar';