import { View, ScrollView } from 'react-native';
import { useRouter } from 'expo-router';

import { Text } from '../text';
import { Pressable } from '../pressable';
import { BlurView } from 'expo-blur';

export function TopNavigationBar() {
  const router = useRouter();
  
  return (
    <View className='absolute top-12 left-0 right-0 h-16 bg-transparent shadow-lg items-center justify-center z-10'>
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
            onPress={() => {router.push('/feed')}}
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
            onPress={() => {router.push('/heatmap')}}
          >
            <Text className='text-white font-semibold'>Heatmap</Text>
          </Pressable>
          
        </ScrollView>
      </BlurView>
    </View>
  );
}