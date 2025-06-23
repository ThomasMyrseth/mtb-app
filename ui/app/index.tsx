// app/index.tsx

import { View, Text, Pressable } from 'react-native';
import { useRouter } from 'expo-router';

export default function Home() {
  const router = useRouter();

  return (
    <View className='flex flex-col items-center justify-center h-full custom-primary'>
      <Text className="text-custom-tertiary">Welcome</Text>
      <Pressable onPress={() => router.push('/auth/login')}>
        <Text>Go to Login</Text>
      </Pressable>
    </View>
  );
}