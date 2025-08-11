
// types/database.ts

export type Ride = {
  id: string;
  start_time: string;
  end_time: string | null;
  title: string;
  description: string | null;
  total_distance: number;
  total_duration: number;
  status: 'active' | 'completed' | 'paused';
  synced: boolean;
  images: string[] | [];
  is_public: boolean;
};

export type RideData = {
  id: string; // ride_id
  timestamp: number;
  latitude: number;
  longitude: number;
  altitude: number | null;
  accuracy: number | null;
  altitude_accuracy: number | null;
  heading: number | null;
  speed: number | null;
};

export type LocationCoords = {
  latitude: number;
  longitude: number;
  altitude: number | null;
  accuracy: number;
  altitudeAccuracy: number;
  heading: number;
  speed: number;
};

export type CreateRideInput = {
  title?: string;
  description?: string;
};

export type LocationPoint = {
  coords: LocationCoords;
  timestamp: number;
};