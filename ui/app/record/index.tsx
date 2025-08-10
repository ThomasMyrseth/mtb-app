import React, { useState, useEffect } from 'react';
import { View, Modal, Dimensions, Switch, Image } from 'react-native';
import { Text } from '@/components/ui/text';
import * as Location from 'expo-location';
import { Button } from '@/components/ui/button';
import { LocationService } from '@/api/services/locationService';
import { BlurView } from 'expo-blur';
import { VStack } from '@/components/ui/vstack';
import RadialGradient from 'react-native-radial-gradient';
import { Play, Square, UploadCloudIcon } from 'lucide-react-native';
import { RideService } from '@/api/services/rideService';
import { ScrollView, TextInput } from 'react-native-gesture-handler';
import * as ImagePicker from 'expo-image-picker';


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
  const [showEndRideModal, setShowEndRideModal] = useState<boolean>(false);
  const [rideTitle, setRideTitle] = useState<string>('');
  const [rideDescription, setRideDescription] = useState<string>('');
  const [images, setImages] = useState<string[]>([]);
  const [isPublic, setIsPublic] = useState<boolean>(false);

  // Get screen dimensions for automatic centering
  const { width, height } = Dimensions.get('window');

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
      setTrackingNow(false);
      
      // Show modal to let user name their ride
      setShowEndRideModal(true);
      
      console.log('Stopped tracking, waiting for ride name');
    } catch (error) {
      console.error('Failed to stop tracking:', error);
    }
  };

  const finishRide = async () => {
    try {
      if (currentRideId) {
        const rideService = RideService.getInstance();
        await rideService.endRide(currentRideId, rideTitle || 'My ride', rideDescription, images, isPublic);
        setCurrentRideId(null);
      }
      
      setShowEndRideModal(false);
      setRideTitle('');
      console.log('Ride ended with title:', rideTitle);
    } catch (error) {
      console.error('Failed to finish ride:', error);
    }
  };

  return (
    <RadialGradient
      colors={trackingNow 
        ? ['#ED3500', '#FDAB9E'] // Red in center, white at edges when recording
        : ['#16610E', '#B0DB9C'] // Green in center, white at edges when ready
      }
      stops={[0.1, 1]} // Control gradient spread - 10% color, then fade to white
      center={[width / 2, height / 2]} // Automatically center based on screen dimensions
      radius={Math.min(width, height) * 0.8} // Responsive radius based on smaller screen dimension
      style={{ 
        flex: 1,
        width: '100%',
        height: '100%'
      }}
    >
      <View className="flex flex-col items-center justify-center p-4">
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
          className="w-full h-full flex flex-col rounded-full items-center justify-center bg-transparent"
        >
          {trackingNow ? (
            <Square size={64} color="white" fill="white" />
          ) : (
            <Play size={64} color="white" fill="white" />
          )}
               
          <Text className='font-semibold text-lg text-white'>
            {trackingNow ? 'Recording...' : 'Start Recording'}
          </Text>
        </Button>
      </View>

      {/* End Ride Modal */}
      <Modal
        visible={showEndRideModal}
        animationType="fade"
        transparent={true}
        statusBarTranslucent={true}
      >
        <View className="flex-1 justify-center items-center">
          <BlurView
            intensity={60}
            tint="light"
            className=" rounded-3xl overflow-hidden p-8 mx-4 w-full max-w-sm"
          >
            <VStack className="gap-6">

              <View>
                <Text className="text-white">
                  Name Your Ride
                </Text>
                <TextInput
                  value={rideTitle}
                  onChangeText={setRideTitle}
                  placeholder="The Ninja, Santa Monica"
                  placeholderTextColor="#ffffff80"
                  className="bg-white/20 border border-white/30 rounded-xl px-4 py-3 text-white"
                  autoFocus={true}
                />
              </View>

              <View>
                <Text className='text-white mb-2'>
                  How was it?
                </Text>
                <TextInput
                  value={rideDescription}
                  onChangeText={setRideDescription}
                  placeholder="Nice evening cruise through the Santa Monica Trails🙌"
                  placeholderTextColor="#ffffff80"
                  className="bg-white/20 border border-white/30 rounded-xl px-4 py-3 text-white"
                  autoFocus={true}
                />
              </View>

              <RideImagePicker setImages={setImages} />

              <View>
                <Text className='text-white'>
                  {images.length > 0 ? 'Do you want to share it with the community?' : 'Add some images to make the post public'}
                </Text>
                <Switch
                  trackColor={{ false: "#767577", true: "#81b0ff" }}
                  thumbColor={isPublic ? "#f5dd4b" : "#f4f3f4"}
                  value={isPublic}
                  onValueChange={setIsPublic}
                  className="mt-2"
                  disabled={!images || images.length === 0}
                />
              </View>


              <View className="flex-row gap-3">
                <Button 
                  onPress={() => {
                    setShowEndRideModal(false);
                    setRideTitle('');
                    // Resume tracking since user cancelled
                    setTrackingNow(true);
                    LocationService.startTracking();
                  }}
                  className="flex-1 rounded-full bg-white/20 border-white/30"
                >
                  <Text className="text-white">Cancel</Text>
                </Button>
                
                <Button 
                  onPress={finishRide}
                  className="flex-1 rounded-full bg-blue-500"
                >
                  <Text className="text-white font-semibold">Save Ride</Text>
                </Button>
              </View>
            </VStack>
          </BlurView>
        </View>
      </Modal>
    </RadialGradient>
  );

}




function RideImagePicker({setImages}: {setImages: React.Dispatch<React.SetStateAction<string[]>>}) {
  const [localImages, setLocalImages] = React.useState<string[]>([]);

  const pickImage = async () => {
    let result = await ImagePicker.launchImageLibraryAsync({
      mediaTypes: ['images', 'videos'],
      aspect: [16, 9],
      quality: 1,
      allowsMultipleSelection: true
    });

    console.log(result);

    if (!result.canceled) {
      const newImageUris = result.assets.map((asset: any) => asset.uri);  
      setLocalImages((prevImages: string[]) => [...prevImages, ...newImageUris]);
      setImages((prevImages: string[]) => [...prevImages, ...newImageUris]);
    }
  };

  return (<View className='flex flex-col'>
    <Text className='text-white'>Pick an image from camera roll</Text>
    <BlurView intensity={100} tint="light" className="rounded-3xl overflow-hidden p-4">
      <Button onPress={pickImage} className='bg-transparent'><UploadCloudIcon className=''/></Button>
      <ScrollView horizontal className='flex flex-row flex-wrap gap-2 m-2 rounded-lg overflow-hidden'>
        {localImages.map((uri, index) => (
          <Image key={index} source={{ uri }} style={{ width: 100, height: 100 }} className='mr-2 rounded-lg' />
        ))}
      </ScrollView>
    </BlurView>
  </View>);
}