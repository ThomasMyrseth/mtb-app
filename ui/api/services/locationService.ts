// services/LocationService.ts
import * as TaskManager from 'expo-task-manager';
import * as Location from 'expo-location';
import { RideService } from './rideService';
import { LocationCoords, LocationPoint } from '@/types/localDB';
import AsyncStorage from '@react-native-async-storage/async-storage';

export class LocationService {
  static TASK_NAME = process.env.EXPO_PUBLIC_LOCATION_TASK_NAME!;
  
  // Initialize the service (call this once at app startup)
  //no need to initialize db as it initializes in a useEffect under _layout.tsx
  static initialize() {
    TaskManager.defineTask(this.TASK_NAME, async ({ data, error }) => {
      if (error) {
        console.error('Background location error:', error.message);
        return Promise.reject(error);
      }
      
      const { locations } = data as { locations: Location.LocationObject[] };
      await this.handleLocationUpdate(locations);
      return Promise.resolve();
    });
  }
  
  private static async handleLocationUpdate(locations: Location.LocationObject[]) {
    try {
      const rideId = await AsyncStorage.getItem('currentRideId');
      if (!rideId) {
        console.warn('No active rideId found in AsyncStorage, skipping location save');
        return;
      }

      for (const location of locations) {
        const locationPoint: LocationPoint = {
          coords: location.coords as LocationCoords,
          timestamp: location.timestamp,
        };
        await RideService.getInstance().saveLocationPoint(rideId, locationPoint);
        console.log('New location saved for ride:', rideId, location.coords);
      }
    } catch (error) {
      console.error('Failed to handle location update:', error);
    }
  }
  
  static async startTracking() {
    console.log("started tracking");
    return Promise.resolve(Location.startLocationUpdatesAsync(this.TASK_NAME, {
      accuracy: Location.Accuracy.High,
      distanceInterval: 10,
      timeInterval: 5000,
      showsBackgroundLocationIndicator: true,
      foregroundService: {
        notificationTitle: "Tracking your ride",
        notificationBody: "Cycling workout in progress",
      },
      pausesUpdatesAutomatically: false,
    }));
  }
  
  static async stopTracking() {
    console.log("stopped tracking");
    return Promise.resolve(Location.stopLocationUpdatesAsync(this.TASK_NAME));
  }
  
  static async isTracking() {
    console.log("checking if tracking");
    return Promise.resolve(Location.hasStartedLocationUpdatesAsync(this.TASK_NAME));
  }
}