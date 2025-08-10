// tasks/locationTask.ts
import * as TaskManager from 'expo-task-manager';
import * as Location from 'expo-location';

const LOCATION_TASK_NAME = process.env.EXPO_PUBLIC_LOCATION_TASK_NAME!;

interface LocationTaskData {
  locations: Location.LocationObject[];
}

// Define the task
TaskManager.defineTask(LOCATION_TASK_NAME, ({ data, error }: {
  data: LocationTaskData; 
  error: TaskManager.TaskManagerError | null;
}) => {
  if (error) {
    console.error('Background location error:', error.message);
    return Promise.reject(error);
  }
  
  const { locations } = data;
  
  console.log('Received new locations', locations);
  
  locations.forEach((location) => {
    console.log('Location:', {
      latitude: location.coords.latitude,
      longitude: location.coords.longitude,
      timestamp: location.timestamp,
      accuracy: location.coords.accuracy,
      speed: location.coords.speed
    });
    
    // Save to storage, calculate distance, etc.
  });

  return Promise.resolve();
});

// Export the task name for use in components
export { LOCATION_TASK_NAME };