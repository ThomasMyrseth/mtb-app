import { useState, useEffect } from 'react';
import * as Location from 'expo-location';

interface LocationState {
  location: Location.LocationObject | null;
  loading: boolean;
  error: string | null;
  permissionGranted: boolean;
}

interface UseCurrentLocationOptions {
  enableHighAccuracy?: boolean;
  timeout?: number;
  maximumAge?: number;
  distanceInterval?: number;
  timeInterval?: number;
  watchPosition?: boolean;
}

export function useCurrentLocation(options: UseCurrentLocationOptions = {}) {
  const {
    enableHighAccuracy = true,
    timeout = 15000, // 15 seconds
    maximumAge = 10000, // 10 seconds
    distanceInterval = 1, // 1 meter
    timeInterval = 1000, // 1 second
    watchPosition = false, // Whether to watch position changes, no just get the current location once
  } = options;

  const [state, setState] = useState<LocationState>({
    location: null,
    loading: true,
    error: null,
    permissionGranted: false,
  });

  const requestLocation = async () => {
    try {
      setState(prev => ({ ...prev, loading: true, error: null }));

      // Request location permissions
      const { status } = await Location.requestForegroundPermissionsAsync();
      
      if (status !== 'granted') {
        setState(prev => ({
          ...prev,
          loading: false,
          error: 'Location permission denied',
          permissionGranted: false,
        }));
        return;
      }

      setState(prev => ({ ...prev, permissionGranted: true }));

      // Get current location
      const location = await Location.getCurrentPositionAsync({
        accuracy: enableHighAccuracy 
          ? Location.Accuracy.BestForNavigation 
          : Location.Accuracy.Balanced,
      });

      setState(prev => ({
        ...prev,
        location,
        loading: false,
        error: null,
      }));

    } catch (error) {
      setState(prev => ({
        ...prev,
        loading: false,
        error: error instanceof Error ? error.message : 'Failed to get location',
      }));
    }
  };

  const startWatching = async () => {
    try {
      const { status } = await Location.requestForegroundPermissionsAsync();
      
      if (status !== 'granted') {
        setState(prev => ({
          ...prev,
          loading: false,
          error: 'Location permission denied',
          permissionGranted: false,
        }));
        return null;
      }

      setState(prev => ({ ...prev, permissionGranted: true }));

      const subscription = await Location.watchPositionAsync(
        {
          accuracy: enableHighAccuracy 
            ? Location.Accuracy.BestForNavigation 
            : Location.Accuracy.Balanced,
          timeInterval,
          distanceInterval,
        },
        (location) => {
          setState(prev => ({
            ...prev,
            location,
            loading: false,
            error: null,
          }));
        }
      );

      return subscription;
    } catch (error) {
      setState(prev => ({
        ...prev,
        loading: false,
        error: error instanceof Error ? error.message : 'Failed to watch location',
      }));
      return null;
    }
  };

  useEffect(() => {
    let subscription: Location.LocationSubscription | null = null;

    if (watchPosition) {
      startWatching().then((sub) => {
        subscription = sub;
      });
    } else {
      requestLocation();
    }

    return () => {
      if (subscription) {
        subscription.remove();
      }
    };
  }, [watchPosition, enableHighAccuracy, timeout, maximumAge, distanceInterval, timeInterval]);

  const refetch = () => {
    if (watchPosition) {
      startWatching();
    } else {
      requestLocation();
    }
  };

  return {
    ...state,
    refetch,
    coordinates: state.location?.coords,
    latitude: state.location?.coords?.latitude,
    longitude: state.location?.coords?.longitude,
    altitude: state.location?.coords?.altitude,
    accuracy: state.location?.coords?.accuracy,
    speed: state.location?.coords?.speed,
    heading: state.location?.coords?.heading,
    timestamp: state.location?.timestamp,
  };
}