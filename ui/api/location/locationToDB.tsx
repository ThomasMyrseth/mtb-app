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
let isProcessingBuffer = false;

// Buffer configuration
const BUFFER_SIZE = 5; // Reduced for testing
const BUFFER_TIME_MS = 3000; // Reduced for testing
let bufferFlushInterval: number | null = null;

// Enhanced logging function
function logDebug(message: string, data?: any) {
    const timestamp = new Date().toISOString();
    console.log(`[${timestamp}] LOCATION_DEBUG: ${message}`, data || '');
}

// Buffer management functions
function addLocationToBuffer(latitude: number, longitude: number, altitude: number = 0, timestamp: number = Date.now()) {
    try {
        logDebug('addLocationToBuffer called', { latitude, longitude, altitude, timestamp, currentRideId });
        
        if (!currentRideId) {
            logDebug('No current ride, skipping location data');
            return false; // Don't throw, just return false
        }

        if (!isValidCoordinate(latitude, longitude)) {
            logDebug('Invalid location data, skipping', { latitude, longitude });
            return false; // Don't throw, just return false
        }

        const locationData = {
            rideId: currentRideId,
            timestamp,
            latitude,
            longitude,
            altitude,
        };

        locationBuffer.push(locationData);
        logDebug(`Location buffered successfully. Buffer size: ${locationBuffer.length}`);

        // Check if buffer should be flushed
        if (locationBuffer.length >= BUFFER_SIZE && !isProcessingBuffer) {
            logDebug('Buffer size reached, triggering flush');
            flushLocationBuffer();
        }
        
        return true;
    } catch (error) {
        logDebug('Error in addLocationToBuffer', error);
        return false; // Don't throw, just return false
    }
}

function isValidCoordinate(lat: number, lng: number): boolean {
    const isValid = (
        typeof lat === 'number' && 
        typeof lng === 'number' &&
        !isNaN(lat) && 
        !isNaN(lng) &&
        lat >= -90 && 
        lat <= 90 &&
        lng >= -180 && 
        lng <= 180
    );
    
    logDebug('Coordinate validation', { lat, lng, isValid });
    return isValid;
}

async function flushLocationBuffer() {
    if (locationBuffer.length === 0) {
        logDebug('Buffer is empty, nothing to flush');
        return;
    }
    
    if (isProcessingBuffer) {
        logDebug('Already processing buffer, skipping flush');
        return;
    }

    logDebug(`Starting buffer flush with ${locationBuffer.length} items`);
    isProcessingBuffer = true;
    
    // Create copy and clear buffer immediately
    const dataToFlush = [...locationBuffer];
    locationBuffer = [];

    try {
        logDebug('Calling insertRideData', { itemCount: dataToFlush.length });
        await insertRideData(dataToFlush);
        logDebug(`Successfully inserted ${dataToFlush.length} location points to database`);
    } catch (error) {
        logDebug('Failed to insert location data', error);
        // Don't re-add to buffer to avoid infinite loops
    } finally {
        isProcessingBuffer = false;
        logDebug('Buffer flush completed');
    }
}

function startBufferFlushTimer() {
    logDebug('Starting buffer flush timer');
    
    if (bufferFlushInterval) {
        logDebug('Clearing existing timer');
        clearInterval(bufferFlushInterval);
    }

    bufferFlushInterval = setInterval(() => {

        logDebug('Timer tick - checking buffer', {
            bufferSize: locationBuffer.length,
            isProcessingBuffer
        })
        
        if (locationBuffer.length > 0 && !isProcessingBuffer) {
            logDebug('Timer triggering buffer flush');
            flushLocationBuffer();
        }
    }, BUFFER_TIME_MS);
    
    logDebug('Buffer flush timer started');
}

function stopBufferFlushTimer() {
    logDebug('Stopping buffer flush timer');
    
    if (bufferFlushInterval) {
        clearInterval(bufferFlushInterval);
        bufferFlushInterval = null;
        logDebug('Buffer flush timer stopped');
    } else {
        logDebug('No timer to stop');
    }
}

// Only define task if it's not already defined
if (!TaskManager.isTaskDefined(LOCATION_TRACKING)) {
    logDebug(`Defining TaskManager task: ${LOCATION_TRACKING}`);
    console.log('Defining TaskManager task:', LOCATION_TRACKING);
    
    TaskManager.defineTask(LOCATION_TRACKING, async ({ data, error }) => {
        // CRITICAL: Never throw errors from this function
        try {
            logDebug('TaskManager task called', { hasError: !!error, hasData: !!data });
            
            if (error) {
                logDebug('TaskManager received error', error);
                return; // Exit gracefully, don't throw
            }

            if (!data) {
                logDebug('TaskManager received no data');
                return; // Exit gracefully, don't throw
            }

            logDebug('TaskManager data received', { dataKeys: Object.keys(data) });
            
            const { locations } = data as { locations: Location.LocationObject[] };
            
            if (!locations) {
                logDebug('No locations in data');
                return; // Exit gracefully, don't throw
            }
            
            if (!Array.isArray(locations)) {
                logDebug('Locations is not an array', { locationsType: typeof locations });
                return; // Exit gracefully, don't throw
            }
            
            logDebug(`Processing ${locations.length} location updates`);
            
            // Process each location update with extensive validation
            for (let i = 0; i < locations.length; i++) {
                const location = locations[i];
                logDebug(`Processing location ${i + 1}/${locations.length}`, {
                    hasLocation: !!location,
                    hasCoords: !!location?.coords
                });
                
                if (!location) {
                    logDebug(`Location ${i} is null/undefined`);
                    continue;
                }
                
                if (!location.coords) {
                    logDebug(`Location ${i} has no coords`);
                    continue;
                }
                
                const { latitude, longitude, altitude } = location.coords;
                const { timestamp } = location;
                
                logDebug(`Location ${i} coords:`, {
                    latitude,
                    longitude,
                    altitude,
                    timestamp
                });
                
                const success = addLocationToBuffer(
                    latitude,
                    longitude,
                    altitude || 0,
                    timestamp
                );
                
                logDebug(`Location ${i} processing result:`, { success });
            }
            
            logDebug('TaskManager task completed successfully');
            
        } catch (taskError) {
            // CRITICAL: Log but don't rethrow
            logDebug('CRITICAL ERROR in TaskManager task', {
                error: taskError,
                message: (taskError as Error)?.message,
                stack: (taskError as Error)?.stack
            });
            
            // DO NOT THROW - this will crash the app
            // Just log and continue
        }
    });
    
    logDebug('TaskManager task defined successfully');
} else {
    logDebug('TaskManager task already defined, skipping');
}

export function useUserLocation() {
    const [isTracking, setIsTracking] = useState<boolean>(false);
    const [currentRideIdState, setCurrentRideIdState] = useState<string | null>(null);
    const [permissionsGranted, setPermissionsGranted] = useState<boolean>(false);

    // Check if location permissions are granted
    useEffect(() => {
        logDebug('useUserLocation effect mounting');
        
        // Request permissions on mount
        const requestPermissions = async () => {
            try {
                logDebug('Requesting location permissions');
                
                const foreground = await Location.requestForegroundPermissionsAsync();
                logDebug('Foreground permission result', foreground);
                
                const background = await Location.requestBackgroundPermissionsAsync();
                logDebug('Background permission result', background);
                
                const granted = foreground.status === 'granted' && background.status === 'granted';
                logDebug('Permissions granted:', granted);
                
                setPermissionsGranted(granted);
            } catch (error) {
                logDebug('Error requesting permissions', error);
            }
        };

        requestPermissions();

        // Cleanup on unmount
        return () => {
            logDebug('useUserLocation effect unmounting');
            stopTracking();
            cleanup();
        };
    }, []);

    const startTracking = async (): Promise<boolean> => {
        logDebug('startTracking called', { permissionsGranted });
        
        if (!permissionsGranted) {
            logDebug('Location permissions not granted');
            return false;
        }

        try {
            logDebug('Starting new ride');
            const rideId = await startNewRide();
            logDebug('New ride result', { rideId });
            
            if (!rideId) {
                logDebug('Failed to start new ride');
                return false;
            }

            // Set module-level current ride ID
            currentRideId = rideId;
            setCurrentRideIdState(rideId);
            logDebug('Ride ID set', { currentRideId, rideId });

            // Start buffer flush timer
            startBufferFlushTimer();

            logDebug('Starting location updates');
            
            // Start location tracking with minimal settings for testing
            await Location.startLocationUpdatesAsync(LOCATION_TRACKING, {
                accuracy: Location.Accuracy.Balanced, // Less aggressive
                timeInterval: 5000, // 5 seconds for testing
                distanceInterval: 5, // 5 meters for testing
                activityType: Location.ActivityType.Fitness,
                showsBackgroundLocationIndicator: true,
                // Remove deferred updates for testing
            });

            logDebug('Checking if location updates started');
            const hasStarted = await Location.hasStartedLocationUpdatesAsync(LOCATION_TRACKING);
            logDebug('Location updates status', { hasStarted });
            
            if (hasStarted) {
                setIsTracking(true);
                logDebug('Location tracking started successfully for ride:', rideId);
                return true;
            } else {
                logDebug('Location updates failed to start, cleaning up');
                await endRide(rideId);
                currentRideId = null;
                setCurrentRideIdState(null);
                stopBufferFlushTimer();
                return false;
            }
        } catch (error) {
            logDebug('Error in startTracking', error);
            return false;
        }
    };

    const stopTracking = async (): Promise<boolean> => {
        logDebug('stopTracking called');
        
        try {
            // Stop location tracking first
            logDebug('Checking if task is registered');
            const isTaskRegistered = await TaskManager.isTaskRegisteredAsync(LOCATION_TRACKING);
            logDebug('Task registration status', { isTaskRegistered });
            
            if (isTaskRegistered) {
                logDebug('Stopping location updates');
                await Location.stopLocationUpdatesAsync(LOCATION_TRACKING);
                logDebug('Location updates stopped');
            }

            // Wait for any pending updates
            logDebug('Waiting for pending updates');
            await new Promise(resolve => setTimeout(resolve, 1000));

            // Flush any remaining buffered data
            logDebug('Flushing remaining buffer data');
            await flushLocationBuffer();
            stopBufferFlushTimer();

            // End database ride
            if (currentRideId) {
                logDebug('Ending ride', { currentRideId });
                await endRide(currentRideId);
                logDebug('Ride ended');
            }

            // Reset state
            currentRideId = null;
            setCurrentRideIdState(null);
            setIsTracking(false);
            locationBuffer = [];
            
            logDebug('Location tracking stopped successfully');
            return true;
        } catch (error) {
            logDebug('Error in stopTracking', error);
            // Force reset even on error
            currentRideId = null;
            setCurrentRideIdState(null);
            setIsTracking(false);
            locationBuffer = [];
            stopBufferFlushTimer();
            return false;
        }
    };

    const getBufferInfo = () => {
        const info = {
            bufferSize: locationBuffer.length,
            currentRideId: currentRideId,
            isProcessingBuffer
        };
        logDebug('getBufferInfo called', info);
        return info;
    };

    const getRegisteredTasks = async (): Promise<string[]> => {
        try {
            logDebug('Getting registered tasks');
            const tasks = await TaskManager.getRegisteredTasksAsync();
            const taskNames = tasks.map(task => task.taskName);
            logDebug('Registered tasks', taskNames);
            return taskNames;
        } catch (error) {
            logDebug('Error getting registered tasks', error);
            return [];
        }
    };

    const cleanup = async () => {
        logDebug('cleanup called');
        try {
            stopBufferFlushTimer();
            if (locationBuffer.length > 0) {
                await flushLocationBuffer();
            }
            logDebug('cleanup completed');
        } catch (error) {
            logDebug('Error in cleanup', error);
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