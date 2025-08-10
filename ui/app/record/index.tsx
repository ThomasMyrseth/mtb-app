import React, { useState, useEffect } from 'react';
import { View } from 'react-native';
import { Text } from '@/components/ui/text';
import * as Location from 'expo-location';
import { Button } from '@/components/ui/button';
import { LocationService } from '@/api/services/locationService';
import { BlurView } from 'expo-blur';
import { VStack } from '@/components/ui/vstack';
import { LinearGradient } from 'expo-linear-gradient';
import { Play, Square } from 'lucide-react-native';
import { RideService } from '@/api/services/rideService';
import { TextInput } from 'react-native-gesture-handler';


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
  const [currentRideId, setCurrentRideId] = useState<string | null>(null);
  const [title, setTitle] = useState<string>('My Ride');

  useEffect(() => {
    const initializePermissionsAndState = async () => {
      // Request permissions
      const granted = await requestPermissions();
      if (granted) {
        setBgLocationEnabled(true);
      }

      // Check if we have an active ride and if tracking is ongoing
      const rideService = RideService.getInstance();
      const activeRide = await rideService.getActiveRide();
      const isTracking = await LocationService.isTracking();
      
      if (activeRide && isTracking) {
        setCurrentRideId(activeRide.id);
        setTrackingNow(true);
        console.log('Restored active ride state:', activeRide.id);
      }
    };

    initializePermissionsAndState();
  }, []);

  const startTracking = async () => {
    try {
      const rideService = RideService.getInstance();
      const rideId = await rideService.startNewRide();
      setCurrentRideId(rideId);
      
      await LocationService.startTracking();
      setTrackingNow(true);
      console.log('Started tracking with ride ID:', rideId);
    } catch (error) {
      console.error('Failed to start tracking:', error);
    }
  };

  const stopTracking = async () => {
    try {
      await LocationService.stopTracking();
      
      if (currentRideId) {
        const rideService = RideService.getInstance();
        await rideService.endRide(currentRideId, title);
        setCurrentRideId(null);
      }
      
      setTrackingNow(false);
      console.log('Stopped tracking and ended ride');
    } catch (error) {
      console.error('Failed to stop tracking:', error);
    }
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
                onPress={async () => {
                  if (trackingNow) {
                    await stopTracking();
                  } else if (bgLocationEnabled) {
                    await startTracking();
                  } else {
                    const granted = await requestPermissions();
                    if (granted) {
                      setBgLocationEnabled(true);
                      await startTracking();
                    } else {
                      console.warn('Background location permission not granted');
                    }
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
            <TextInput
              value={title}
              onChangeText={setTitle}
              className="bg-white/20 border-white/30"
              placeholder="Ride Title"
            />
          </VStack>
          <DisplayAllRides />
        </BlurView>
      </View>
    </LinearGradient>
  );

}


const DisplayAllRides = () => {
  const [rides, setRides] = useState<any[]>([]);

  useEffect(() => {
    const fetchRides = async () => {
      const rideService = RideService.getInstance();
      const allRides = await rideService.getAllRides();
      console.log('All rides:', allRides);
      setRides(allRides);
    };
    
    fetchRides();
  }, []);

  return (
    <View>
      {rides.map(ride => (
        <View key={ride.id}>
          <Text className="text-white text-sm">{ride.title}</Text>
          <DisplayRideData rideId={ride.id} />
        </View>
      ))}
    </View>
  );
};

const DisplayRideData = ({ rideId }: { rideId: string }) => {
  const [rideData, setRideData] = useState<any[]>([]);

  useEffect(() => {
    const fetchRideData = async () => {
      const rideService = RideService.getInstance();
      const data = await rideService.getRideData(rideId);
      console.log(`Ride data for ${rideId}:`, data);
      setRideData(data);
    };

    fetchRideData();
  }, [rideId]);

  return (
    <View>
      {rideData.map(point => (
        <Text key={point.latitude} className="text-white text-sm">{point.timestamp}</Text>
      ))}
    </View>
  );
};
