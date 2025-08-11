// services/RideService.ts
import DatabaseService from './databaseService';
import { Ride, RideData, CreateRideInput, LocationPoint } from '@/types/localDB';
import * as Crypto from 'expo-crypto';
import AsyncStorage from '@react-native-async-storage/async-storage';

export class RideService {
    private static instance: RideService;
    private currentRideId: string | null = null;

    private constructor() {}

    static getInstance(): RideService {
        if (!RideService.instance) {
        RideService.instance = new RideService();
        }
        return RideService.instance;
    }

    // RIDE MANAGEMENT
    async startNewRide(input: CreateRideInput = {}): Promise<string> {
        try {
        // await DatabaseService.getInstance().resetDatabase(); //also creates tables
        const db = await DatabaseService.getInstance().getDatabase();
        const rideId = Crypto.randomUUID(); // Generate a unique ride ID
        
        await db.runAsync(
            `INSERT INTO rides (id, start_time, title, description, status, synced) 
            VALUES (?, ?, ?, ?, ?, ?)`,
            [
            rideId, 
            new Date().toISOString(), 
            input.title || 'My ride',
            input.description || null,
            'active',
            0
            ]
        );

        this.currentRideId = rideId;
        await AsyncStorage.setItem('currentRideId', rideId);
        console.log('New ride started and stored in AsyncStorage:', rideId);
        return rideId;
        } catch (error) {
        console.error('Failed to start new ride:', error);
        throw error;
        }
    }

    async endRide(rideId: string, isPublic: boolean, title? :string, description?: string, images?: string[]): Promise<boolean> {
        try {
        const db = await DatabaseService.getInstance().getDatabase();
        
        await db.runAsync(
            `UPDATE rides 
            SET end_time = ?, status = ?, title = ?, description = ?, images = ?, is_public = ?
            WHERE id = ?`,
            [
            new Date().toISOString(),
            'completed',
            title || 'My ride',
            description || null,
            JSON.stringify(images || []),
            isPublic,
            rideId
            ]
        );

        if (this.currentRideId === rideId) {
            this.currentRideId = null;
        }

        if (this.currentRideId === rideId) {
            this.currentRideId = null;
        }

        await AsyncStorage.removeItem('currentRideId');
        console.log('Ride ended and removed from AsyncStorage:', rideId);
        return true;
        } catch (error) {
        console.error('Failed to end ride:', error);
        return false;
        }
    }

    // LOCATION DATA
    async saveLocationPoint(rideId: string, location: LocationPoint): Promise<void> {
        try {
        const db = await DatabaseService.getInstance().getDatabase();
        
        await db.runAsync(
            `INSERT INTO ride_data (
            id, ride_id, timestamp, latitude, longitude, altitude, 
            accuracy, altitude_accuracy, heading, speed
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [
            Crypto.randomUUID(),
            rideId,
            location.timestamp,
            location.coords.latitude,
            location.coords.longitude,
            location.coords.altitude,
            location.coords.accuracy,
            location.coords.altitudeAccuracy,
            location.coords.heading,
            location.coords.speed
            ]
        );
        } catch (error) {
            console.error('Failed to save location point:', error);
            throw error;
        }
    }

    // QUERIES
    async getAllRides(): Promise<Ride[]> {
        try {
        const db = await DatabaseService.getInstance().getDatabase();
        const result = await db.getAllAsync('SELECT * FROM rides ORDER BY start_time DESC');
        
        return result.map((row: any) => ({
            id: row.id,
            start_time: row.start_time,
            end_time: row.end_time,
            title: row.title,
            description: row.description,
            total_distance: row.total_distance || 0,
            total_duration: row.total_duration || 0,
            status: row.status || 'active',
            images: row.images ? JSON.parse(row.images) : [],
            synced: Boolean(row.synced),
            is_public: Boolean(row.is_public)
        }));
        } catch (error) {
        console.error('Failed to get all rides:', error);
        return [];
        }
    }

    async getRideData(rideId: string): Promise<RideData[]> {
        try {
        const db = await DatabaseService.getInstance().getDatabase();
        const result = await db.getAllAsync(
            'SELECT * FROM ride_data WHERE ride_id = ? ORDER BY timestamp ASC',
            [rideId]
        );
        
        return result.map((row: any) => ({
            id: row.id,
            timestamp: row.timestamp,
            latitude: row.latitude,
            longitude: row.longitude,
            altitude: row.altitude,
            accuracy: row.accuracy,
            altitude_accuracy: row.altitude_accuracy,
            heading: row.heading,
            speed: row.speed
        }));
        } catch (error) {
        console.error('Failed to get ride data:', error);
        return [];
        }
    }

    async getActiveRide(): Promise<Ride | null> {
        try {
        const db = await DatabaseService.getInstance().getDatabase();
        const result = await db.getFirstAsync(
            'SELECT * FROM rides WHERE status = ? ORDER BY start_time DESC LIMIT 1',
            ['active']
        );
        
        if (!result) return null;

        return {
            id: (result as any).id,
            start_time: (result as any).start_time,
            end_time: (result as any).end_time,
            title: (result as any).title,
            description: (result as any).description,
            total_distance: (result as any).total_distance || 0,
            total_duration: (result as any).total_duration || 0,
            status: (result as any).status,
            synced: Boolean((result as any).synced),
            is_public: Boolean((result as any).is_public),
            images: []
        };
        } catch (error) {
        console.error('Failed to get active ride:', error);
        return null;
        }
    }

    getCurrentRideId(): string | null {
        return this.currentRideId;
    }

    setCurrentRideId(rideId: string | null): void {
        this.currentRideId = rideId;
    }

    async restoreCurrentRideFromStorage(): Promise<void> {
        try {
        const rideId = await AsyncStorage.getItem('currentRideId');
        if (rideId) {
            // Verify the ride is still active in the database
            const activeRide = await this.getActiveRide();
            if (activeRide && activeRide.id === rideId) {
            this.currentRideId = rideId;
            console.log('Restored current rideId from AsyncStorage:', rideId);
            } else {
            // Clean up stale AsyncStorage entry
            await AsyncStorage.removeItem('currentRideId');
            console.log('Removed stale rideId from AsyncStorage');
            }
        }
        } catch (error) {
        console.error('Failed to restore current ride from storage:', error);
        }
    }

   async  deleteAllRides(): Promise<void> {
    try {
      const db = await DatabaseService.getInstance().getDatabase();
      await db.runAsync('DELETE FROM rides WHERE true');
      console.log('Deleted all rides');
    } catch (error) {
      console.error('Failed to delete ride:', error);
      throw error;
    }
  }
}