// services/LocationService.ts
import * as TaskManager from 'expo-task-manager';
import * as Location from 'expo-location';

export class LocationService {
  static TASK_NAME = process.env.EXPO_PUBLIC_LOCATION_TASK_NAME!;
  
  // Initialize the service (call this once at app startup)
  static initialize() {
    TaskManager.defineTask(this.TASK_NAME, ({ data, error }) => {
      if (error) {
        console.error('Background location error:', error.message);
        return Promise.reject(error);
      }
      
      const { locations } = data as { locations: Location.LocationObject[] };
      this.handleLocationUpdate(locations);
      return Promise.resolve();
    });
  }
  
  private static handleLocationUpdate(locations: Location.LocationObject[]) {
    locations.forEach((location) => {
      // Process location
      console.log('New location:', location.coords);
    });
    return Promise.resolve();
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