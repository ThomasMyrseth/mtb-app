// app/index.tsx

import { View, Text, Pressable } from 'react-native';
import { useRouter } from 'expo-router';

export default function Home() {
  const router = useRouter();

  return (
    <View className='flex flex-col items-center justify-center h-full'>
      <Text className="text-red-400">Welcome</Text>
      <Pressable onPress={() => router.push('/auth')}>
        <Text>Go to Login</Text>
      </Pressable>
    </View>
  );
}