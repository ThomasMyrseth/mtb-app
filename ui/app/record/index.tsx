import React, { useState } from 'react';
import { Button, View } from 'react-native';
import { Text } from '@/components/ui/text';
import * as TaskManager from 'expo-task-manager';
import * as Location from 'expo-location';


const LOCATION_TASK_NAME = 'background-location-task';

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

  requestPermissions().then((granted) => {
    if (granted) {
      setBgLocationEnabled(true);
    }
  });



  TaskManager.defineTask(LOCATION_TASK_NAME, ({ data, error }) => {
    if (error) {
      console.error('Background location error:', error);
      return Promise.reject(error);
    }
    
    if (data) {
      const { locations } = data as { locations : Location.LocationObject[]};
      console.log('Background location received:', locations);
      return Promise.resolve(locations);
    }
    
    // Always return a promise, even if no data
    return Promise.resolve();
  });

  return (
    <View className='flex items-center justify-center h-full'>
      <Text>{bgLocationEnabled ? 'Background location is enabled' : 'Background location is disabled'}</Text>
      {!bgLocationEnabled && (
        <Button
          title="Enable Background Location"
          onPress={() => requestPermissions().then((granted) => {
              if (granted) {
                setBgLocationEnabled(true);
              } else {
                console.warn('Background location permission not granted');
              }
            })
          } 
        />
      )}
    </View>
  );

}
