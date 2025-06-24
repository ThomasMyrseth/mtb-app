// app/index.tsx

import { View, Text, Pressable } from 'react-native';
import { useRouter } from 'expo-router';
import { getCurrentUser } from '@/api/auth/user';

export default function Home() {
  const router = useRouter();
  getCurrentUser().then(user => {
    if (user) {
      router.push('/feed'); // Redirect to home page if user is logged in
    } else {
      router.push('/auth/login'); // Redirect to login page if no user is logged in
    }
  })

  return (
    <View className='flex flex-col items-center justify-center h-full custom-primary'>
      <Text className="text-custom-tertiary">Welcome</Text>
      <Pressable onPress={() => router.push('/auth/login')}>
        <Text>Go to Login</Text>
      </Pressable>
    </View>
  );
}