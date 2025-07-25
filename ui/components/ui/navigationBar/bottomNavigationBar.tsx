import { View, TouchableOpacity } from 'react-native';
import { useRouter } from 'expo-router';

import { Box } from '../box';
import { Text } from '../text';
import { Pressable } from '../pressable';
import { BlurView } from 'expo-blur';
import { ScrollView } from 'react-native';
import { Pre } from '@expo/html-elements';

export function BottomNavigationBar() {
  const router = useRouter();
  return (<View className='absolute bottom-8 left-0 right-0 h-16 bg-transparent shadow-lg items-center justify-center'>
    <BlurView intensity={20} tint="dark" blurReductionFactor={6} className='m-4 rounded-full overflow-hidden w-2/3 '>
        <ScrollView
          horizontal
          showsHorizontalScrollIndicator={false}
          contentContainerStyle={{ alignItems: 'center', paddingHorizontal: 24 }}
          className="h-12"
        >
          <Pressable className="mx-4" onPress={() => {router.push('/feed')}}>
            <Text className='text-white'>Home</Text>
          </Pressable>
          <Pressable className="mx-4" onPress={() => {router.push('/record')}}>
            <Text className='text-white'>Record</Text>
          </Pressable>
          <Pressable className="mx-4" onPress={() => {router.push('/profile')}}>
            <Text className='text-white'>Profile</Text>
          </Pressable>
          <Pressable className="mx-4" onPress={() => {router.push('/auth/login')}}>
            <Text className='text-white'>Settings</Text>
          </Pressable>
        </ScrollView>
    </BlurView>
  </View>
  );
}