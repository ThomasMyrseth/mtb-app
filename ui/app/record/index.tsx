import { useUserLocation } from '@/api/location/locationToDB';
import React from 'react';
import { View, ScrollView } from 'react-native';
import { Button, ButtonText } from '@/components/ui/button';
import { LinearGradient } from 'expo-linear-gradient';
import { BlurView } from 'expo-blur';
import { VStack } from '@/components/ui/vstack';
import { Text } from '@/components/ui/text';
import { Heading } from '@/components/ui/heading';
import { MapPin, Timer, Activity } from 'lucide-react-native';

export default function RecordPage() {
  const { 
    isTracking, 
    currentRideId: currentRideIdState, 
    permissionsGranted, 
    startTracking, 
    stopTracking, 
    getBufferInfo 
  } = useUserLocation();

  const bufferInfo = getBufferInfo();

  if (!permissionsGranted) {
    return (
      <LinearGradient
        colors={['#F1F0E9', '#41644A', '#0D4715', '#E9762B']}
        style={{ flex: 1 }}
      >
        <View className="flex-1 justify-center items-center p-4">
          <BlurView
            intensity={70}
            tint="default"
            blurReductionFactor={6}
            className="p-6 rounded-xl overflow-hidden"
          >
            <VStack className="items-center gap-4">
              <Heading size="2xl" className="text-center">Location Permissions Required</Heading>
              <Text className="text-center text-white">
                Please grant location permissions to track your rides.
              </Text>
            </VStack>
          </BlurView>
        </View>
      </LinearGradient>
    );
  }

  return (
    <LinearGradient
      colors={['#F1F0E9', '#41644A', '#0D4715', '#E9762B']}
      style={{ flex: 1 }}
    >
      <ScrollView
        showsVerticalScrollIndicator={false}
        contentContainerStyle={{
          gap: 8,
          padding: 16,
        }}
      >
        {/* Main Recording Controls */}
        <BlurView
          intensity={70}
          tint="default"
          blurReductionFactor={6}
          className="p-6 rounded-xl overflow-hidden"
        >
          <VStack className="items-center gap-4">
            <Heading size="3xl" className="text-center">
              {isTracking ? 'Recording Active' : 'Ready to Record'}
            </Heading>
            
            {currentRideIdState && (
              <Text className="text-sm text-white text-center">
                Ride ID: {currentRideIdState}
              </Text>
            )}

            <Button
              onPress={isTracking ? stopTracking : startTracking}
              className={`px-8 py-4 rounded-full ${
                isTracking ? 'bg-red-500' : 'bg-green-500'
              }`}
              size="lg"
            >
              <ButtonText className="text-white font-bold text-lg">
                {isTracking ? 'Stop Recording' : 'Start Recording'}
              </ButtonText>
            </Button>
          </VStack>
        </BlurView>

        {/* Current Ride Stats */}
        {isTracking && (
          <BlurView
            intensity={70}
            tint="default"
            blurReductionFactor={6}
            className="p-4 rounded-xl overflow-hidden"
          >
            <VStack className="gap-3">
              <Heading size="xl" className="text-center mb-2">Live Stats</Heading>
              
              <View className="flex-row justify-between items-center">
                <View className="flex-row items-center gap-2">
                  <Timer size={20} color="white" />
                  <Text className="text-white">Duration</Text>
                </View>
                <Text className="text-white font-bold">Recording...</Text>
              </View>

              <View className="flex-row justify-between items-center">
                <View className="flex-row items-center gap-2">
                  <Activity size={20} color="white" />
                  <Text className="text-white">Points Collected</Text>
                </View>
                <Text className="text-white font-bold">{bufferInfo.bufferSize}</Text>
              </View>

              <View className="flex-row justify-between items-center">
                <View className="flex-row items-center gap-2">
                  <MapPin size={20} color="white" />
                  <Text className="text-white">Status</Text>
                </View>
                <Text className="text-green-400 font-bold">Active</Text>
              </View>
            </VStack>
          </BlurView>
        )}

        {/* Recording Info */}
        <BlurView
          intensity={70}
          tint="default"
          blurReductionFactor={6}
          className="p-4 rounded-xl overflow-hidden"
        >
          <VStack className="gap-3">
            <Heading size="xl" className="text-center mb-2">Recording Settings</Heading>
            
            <View className="flex-row justify-between items-center">
              <Text className="text-white">GPS Accuracy</Text>
              <Text className="text-white font-bold">Best for Navigation</Text>
            </View>

            <View className="flex-row justify-between items-center">
              <Text className="text-white">Update Interval</Text>
              <Text className="text-white font-bold">1 second</Text>
            </View>

            <View className="flex-row justify-between items-center">
              <Text className="text-white">Distance Filter</Text>
              <Text className="text-white font-bold">1 meter</Text>
            </View>

            <View className="flex-row justify-between items-center">
              <Text className="text-white">Background Recording</Text>
              <Text className="text-green-400 font-bold">Enabled</Text>
            </View>
          </VStack>
        </BlurView>

        {/* Tips */}
        <BlurView
          intensity={70}
          tint="default"
          blurReductionFactor={6}
          className="p-4 rounded-xl overflow-hidden"
        >
          <VStack className="gap-2">
            <Heading size="lg" className="text-center mb-2">💡 Recording Tips</Heading>
            <Text className="text-white text-sm">• Keep the app running for best accuracy</Text>
            <Text className="text-white text-sm">• Ensure good GPS signal before starting</Text>
            <Text className="text-white text-sm">• Recording continues in background</Text>
            <Text className="text-white text-sm">• Data is automatically saved during recording</Text>
          </VStack>
        </BlurView>
      </ScrollView>
    </LinearGradient>
  );
}