// import * as Location from 'expo-location';
// import { startNewRide, endRide, insertRideData } from '../local-db/sqlMethods';

// export interface LocationPoint {
//   latitude: number;
//   longitude: number;
//   altitude: number | null;
//   timestamp: number;
// }

// export class RideRecorder {
//   private currentRideId: string | null = null;
//   private isRecording: boolean = false;
//   private locationSubscription: Location.LocationSubscription | null = null;
//   private recordingInterval: number = 2000; // 2 seconds

//   async startRecording(title: string = 'New Ride'): Promise<boolean> {
//     try {
//       // Request location permissions
//       const { status } = await Location.requestForegroundPermissionsAsync();
//       if (status !== 'granted') {
//         console.error('Location permission not granted');
//         return false;
//       }

//       // Start new ride in database
//       const rideId = await startNewRide(title);
//       if (!rideId) {
//         console.error('Failed to create new ride');
//         return false;
//       }

//       this.currentRideId = rideId;
//       this.isRecording = true;

//       // Start location tracking
//       this.locationSubscription = await Location.watchPositionAsync(
//         {
//           accuracy: Location.Accuracy.BestForNavigation,
//           timeInterval: this.recordingInterval,
//           distanceInterval: 5, // minimum 5 meters between updates
//         },
//         this.handleLocationUpdate.bind(this)
//       );

//       console.log('Recording started:', rideId);
//       return true;
//     } catch (error) {
//       console.error('Failed to start recording:', error);
//       return false;
//     }
//   }

//   async stopRecording(): Promise<boolean> {
//     try {
//       if (!this.currentRideId || !this.isRecording) {
//         console.warn('No active recording to stop');
//         return false;
//       }

//       // Stop location tracking
//       if (this.locationSubscription) {
//         this.locationSubscription.remove();
//         this.locationSubscription = null;
//       }

//       // End ride in database
//       const success = await endRide(this.currentRideId);
      
//       if (success) {
//         console.log('Recording stopped:', this.currentRideId);
//         this.currentRideId = null;
//         this.isRecording = false;
//         return true;
//       } else {
//         console.error('Failed to end ride in database');
//         return false;
//       }
//     } catch (error) {
//       console.error('Failed to stop recording:', error);
//       return false;
//     }
//   }

//   private async handleLocationUpdate(location: Location.LocationObject) {
//     if (!this.currentRideId || !this.isRecording) {
//       return;
//     }

//     try {
//       const gpsPoint = {
//         rideId: this.currentRideId,
//         latitude: location.coords.latitude,
//         longitude: location.coords.longitude,
//         altitude: location.coords.altitude || 0,
//         timestamp: location.timestamp,
//       };

//       await insertRideData([gpsPoint]);
//     } catch (error) {
//       console.error('Failed to save GPS point:', error);
//     }
//   }

//   getCurrentRideId(): string | null {
//     return this.currentRideId;
//   }

//   isCurrentlyRecording(): boolean {
//     return this.isRecording;
//   }

//   setRecordingInterval(milliseconds: number) {
//     this.recordingInterval = milliseconds;
//   }
// }

// // Export a singleton instance
// export const rideRecorder = new RideRecorder();