import React, { useState } from 'react';
import { View } from 'react-native';
import { Text } from '@/components/ui/text';
import * as Location from 'expo-location';
import { Button } from '@/components/ui/button';
import { LocationService } from '@/api/services/locationService';
import { BlurView } from 'expo-blur';
import { VStack } from '@/components/ui/vstack';
import { LinearGradient } from 'expo-linear-gradient';
import { Play, Square } from 'lucide-react-native';

const requestPermissions = async () => {
  const { status: foregroundStatus } = await Location.requestForegroundPermissionsAsync();
  if (foregroundStatus === 'granted') {
    const { status: backgroundStatus } = await Location.requestBackgroundPermissionsAsync();
    if (backgroundStatus === 'granted') {
      return true;
      };
    }
  return false;
};



export default function RecordPage() {
  const [bgLocationEnabled, setBgLocationEnabled] = useState<boolean>(false);
  const [trackingNow, setTrackingNow] = useState<boolean>(false);

  requestPermissions().then((granted) => {
    if (granted) {
      setBgLocationEnabled(true);
    }
  });

  const startTracking = () => {
    LocationService.startTracking()
      .then(() => {
        setTrackingNow(true);
      });
  };

  const stopTracking = () => {
    LocationService.stopTracking()
      .then(() => {
        setTrackingNow(false);
      });
  };

  return (
    <LinearGradient
      colors={['#4F46E5', '#7C3AED', '#EC4899']}
      start={{x: 0, y: 0}}
      end={{x: 1, y: 1}}
      style={{ flex: 1 }}
    >
      <View className="flex-1 items-center justify-center p-4">
        <BlurView
          intensity={70}
          tint="default"
          blurReductionFactor={6}
          className="rounded-3xl overflow-hidden p-8 w-full max-w-sm"
        >
          <VStack className="items-center gap-6 w-full">
            <Text className="text-lg text-white/80 text-center">
              {bgLocationEnabled ? 'Background location is enabled' : 'Background location is disabled'}
            </Text>
            
            {!bgLocationEnabled && (
              <Button
                onPress={() => requestPermissions().then((granted) => {
                    if (granted) {
                      setBgLocationEnabled(true);
                    } else {
                      console.warn('Background location permission not granted');
                    }
                  })
                }
                className="bg-white/20 border-white/30"
              >
                <Text className="text-white">Enable Location</Text>
              </Button>
            )}

            <View className="items-center gap-4">
              <Button
                onPress={() => {
                  if (trackingNow) {
                    stopTracking();
                  } else if (bgLocationEnabled) {
                    startTracking();
                  } else {
                    requestPermissions().then((granted) => {
                      if (granted) {
                        setBgLocationEnabled(true);
                        startTracking();
                      } else {
                        console.warn('Background location permission not granted');
                      }
                    });
                  }
                }}
                className={`w-32 h-32 rounded-full items-center justify-center ${
                  trackingNow 
                    ? 'bg-red-500 hover:bg-red-600' 
                    : 'bg-green-500 hover:bg-green-600'
                }`}
              >
                {trackingNow ? (
                  <Square size={48} color="white" fill="white" />
                ) : (
                  <Play size={48} color="white" fill="white" />
                )}
              </Button>
              
              <Text className="text-white font-semibold text-lg">
                {trackingNow ? 'Recording...' : 'Start Recording'}
              </Text>
            </View>
          </VStack>
        </BlurView>
      </View>
    </LinearGradient>
  );

}
