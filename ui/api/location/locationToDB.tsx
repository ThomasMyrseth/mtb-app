import { useState, useEffect } from 'react';
import * as Location from 'expo-location';
import * as TaskManager from 'expo-task-manager';
import { startNewRide, endRide, insertRideData } from '../local-db/sqlMethods';
const LOCATION_TRACKING = 'location-tracking';

type LocationBuffer = {
    rideId: string;
    timestamp: number;
    latitude: number;
    longitude: number;
    altitude: number;
}

// Module-level state for location buffering
let currentRideId: string | null = null;
let locationBuffer: LocationBuffer[] = [];

// Buffer configuration
const BUFFER_SIZE = 10;
const BUFFER_TIME_MS = 5000;
let bufferFlushInterval: number | null = null;

// Buffer management functions
function addLocationToBuffer(latitude: number, longitude: number, altitude: number = 0, timestamp: number = Date.now()) {
    if (!currentRideId) {
        console.warn('No current ride, skipping location data');
        return;
    }

    const locationData = {
        rideId: currentRideId,
        timestamp,
        latitude,
        longitude,
        altitude,
    };

    locationBuffer.push(locationData);
    console.log(`Location buffered: ${latitude}, ${longitude} (Buffer: ${locationBuffer.length})`);

    // Check if buffer should be flushed
    if (locationBuffer.length >= BUFFER_SIZE) {
        flushLocationBuffer();
    }
}

async function flushLocationBuffer() {
    if (locationBuffer.length === 0) {
        return;
    }

    try {
        await insertRideData([...locationBuffer]);
        console.log(`Inserted ${locationBuffer.length} location points to database`);
        locationBuffer = [];
    } catch (error) {
        console.error('Failed to insert location data:', error);
    }
}

function startBufferFlushTimer() {
    if (bufferFlushInterval) {
        clearInterval(bufferFlushInterval);
    }
    
    bufferFlushInterval = setInterval(() => {
        if (locationBuffer.length > 0) {
            flushLocationBuffer();
        }
    }, BUFFER_TIME_MS);
}

function stopBufferFlushTimer() {
    if (bufferFlushInterval) {
        clearInterval(bufferFlushInterval);
        bufferFlushInterval = null;
    }
}

// Define the TaskManager task
TaskManager.defineTask(LOCATION_TRACKING, async ({ data, error }) => {
    if (error) {
        console.error('Location tracking task error:', error);
        return;
    }

    if (data) {
        const { locations } = data as { locations: Location.LocationObject[] };
        
        console.log(`Processing ${locations.length} location updates`);
        
        // Process each location update
        for (const location of locations) {
            addLocationToBuffer(
                location.coords.latitude,
                location.coords.longitude,
                location.coords.altitude || 0,
                location.timestamp
            );
        }
    }
});

export function useUserLocation() {
    const [isTracking, setIsTracking] = useState<boolean>(false);
    const [currentRideIdState, setCurrentRideIdState] = useState<string | null>(null);
    const [permissionsGranted, setPermissionsGranted] = useState<boolean>(false);

    // Check if location permissions are granted
    useEffect(() => {
        // Request permissions on mount
        const requestPermissions = async () => {
            const foreground = await Location.requestForegroundPermissionsAsync();
            const background = await Location.requestBackgroundPermissionsAsync();
            setPermissionsGranted(
                foreground.status === 'granted' && background.status === 'granted'
            );
        };

        requestPermissions();

        // Cleanup on unmount
        return () => {
            stopTracking();
            cleanup();
        };
    }, []);

    const startTracking = async (): Promise<boolean> => {
        if (!permissionsGranted) {
            console.error('Location permissions not granted');
            return false;
        }

        try {
            // Start database ride
            const rideId = await startNewRide();
            
            if (!rideId) {
                console.error('Failed to start new ride');
                return false;
            }

            // Set module-level current ride ID
            currentRideId = rideId;
            setCurrentRideIdState(rideId);

            // Start buffer flush timer
            startBufferFlushTimer();

            // Start location tracking
            await Location.startLocationUpdatesAsync(LOCATION_TRACKING, {
                accuracy: Location.Accuracy.BestForNavigation,
                timeInterval: 1000, // 1 second
                distanceInterval: 1, // 1 meter
                activityType: Location.ActivityType.Fitness,
                showsBackgroundLocationIndicator: true,
                deferredUpdatesInterval: 2000, // 2 seconds
                deferredUpdatesDistance: 2, // 2 meters
            });

            const hasStarted = await Location.hasStartedLocationUpdatesAsync(LOCATION_TRACKING);
            
            if (hasStarted) {
                setIsTracking(true);
                console.log('Location tracking started for ride:', rideId);
                return true;
            } else {
                // Failed to start, cleanup the ride
                await endRide(rideId);
                currentRideId = null;
                setCurrentRideIdState(null);
                stopBufferFlushTimer();
                return false;
            }
        } catch (error) {
            console.error('Failed to start location tracking:', error);
            return false;
        }
    };

    const stopTracking = async (): Promise<boolean> => {
        try {
            // Flush any remaining buffered data
            await flushLocationBuffer();
            stopBufferFlushTimer();

            // End database ride
            if (currentRideId) {
                await endRide(currentRideId);
            }

            // Stop location tracking
            const isTaskRegistered = await TaskManager.isTaskRegisteredAsync(LOCATION_TRACKING);
            if (isTaskRegistered) {
                await Location.stopLocationUpdatesAsync(LOCATION_TRACKING);
            }

            // Reset state
            currentRideId = null;
            setCurrentRideIdState(null);
            setIsTracking(false);
            locationBuffer = [];
            
            console.log('Location tracking stopped');
            return true;
        } catch (error) {
            console.error('Failed to stop location tracking:', error);
            return false;
        }
    };

    const getBufferInfo = () => {
        return {
            bufferSize: locationBuffer.length,
            currentRideId: currentRideId
        };
    };

    const getRegisteredTasks = async (): Promise<string[]> => {
        try {
            const tasks = await TaskManager.getRegisteredTasksAsync();
            return tasks.map(task => task.taskName);
        } catch (error) {
            console.error('Failed to get registered tasks:', error);
            return [];
        }
    };

    const cleanup = async () => {
        stopBufferFlushTimer();
        if (locationBuffer.length > 0) {
            await flushLocationBuffer();
        }
    };

    return {
        isTracking,
        currentRideId: currentRideIdState,
        permissionsGranted,
        startTracking,
        stopTracking,
        getBufferInfo,
        getRegisteredTasks,
        cleanup
    };
}