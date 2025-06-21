// app/home/index.tsx
import { View, Text, Button } from 'react-native';
import { useNavigation } from '@react-navigation/native';
import { RootStackParamList } from '../navigation';
import type { NativeStackNavigationProp } from '@react-navigation/native-stack';
import { Radio, RadioGroup, RadioLabel } from '@/components/ui/radio';

export default function Home() {
    const navigation = useNavigation<NativeStackNavigationProp<RootStackParamList>>();

  return (
    <View className="flex-1 items-center justify-center bg-white p-4">
      <Text className="text-3xl font-bold underline">Hello home!</Text>
      <Text className="text-lg text-red-700">Welcome to your app!</Text>
      <Button title="Go to Leaderboard" onPress={() => navigation.navigate('Leaderboard')} />
      <Button title="Go to Auth" onPress={() => navigation.navigate('Auth')} />


      <RadioGroup>
        <Radio value="option1" className="mb-2">
          <RadioLabel>Option 1</RadioLabel>
        </Radio>
      </RadioGroup>
      
    </View>
  );
}