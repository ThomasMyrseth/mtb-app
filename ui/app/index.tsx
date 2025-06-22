// app/index.tsx

import { View, Text, Pressable } from 'react-native';
import { useRouter } from 'expo-router';

export default function Home() {
  const router = useRouter();

  return (
    <View>
      <Text>Welcome</Text>
      <Pressable onPress={() => router.push('/auth')}>
        <Text>Go to Login</Text>
      </Pressable>
    </View>
  );
}