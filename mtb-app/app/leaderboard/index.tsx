import { View, Text } from 'react-native';

export default function Leaderboard() {
  return (
    <View className="flex-1 items-center justify-center bg-white p-4">
      <Text className="text-3xl font-bold underline">Leaderboard</Text>
      <Text className="text-lg text-red-700">
        This is the leaderboard page.
      </Text>
    </View>
  );
}