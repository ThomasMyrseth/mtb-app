import * as BackgroundTask from 'expo-background-task';
import * as SecureStore from 'expo-secure-store';
import * as TaskManager from 'expo-task-manager';
import * as Location from 'expo-location';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { BackgroundTaskResult } from 'expo-background-task';

import api from '../axios/axios-api';
import { User } from '@/app/types/user';
import { FileDigit } from 'lucide-react-native';

const BACKGROUND_TASK_IDENTIFIER = 'background-location-task';
const MINIMUM_INTERVAL = 15; // minutes
const LOCATION_KEY = 'background-location';

export type LocationData = {
  latitude: number;
  longitude: number;
  timestamp: number;
};

export async function initializeBackgroundTask( innerAppMountedPromise: Promise<void> ) {

  TaskManager.defineTask(
    BACKGROUND_TASK_IDENTIFIER,
    async () => {
      console.log('Background task started');

      await innerAppMountedPromise; // Ensure the app is mounted before proceeding
      await Location.requestBackgroundPermissionsAsync(); //do not run task until permissions are granted

      //dummy task to fetch user data
      try {
        const user = await api.get<User>('/user/me');
        console.log('Fetched user:', user.data);
      } catch (error) {
        console.error('Error fetching user:', error);
      }
      finally{
        console.log('Background task completed');
      }

      return null;
    }
  );

  //   Register the task
  if (!(await TaskManager.isTaskRegisteredAsync(BACKGROUND_TASK_IDENTIFIER))) {
    await BackgroundTask.registerTaskAsync(BACKGROUND_TASK_IDENTIFIER, {
      minimumInterval: MINIMUM_INTERVAL,
    });
    console.log(
      `Background task with ID: ${BACKGROUND_TASK_IDENTIFIER} registered`
    );
  }
  else {
    console.log(`Background task ${BACKGROUND_TASK_IDENTIFIER} already registered`);
  }

}