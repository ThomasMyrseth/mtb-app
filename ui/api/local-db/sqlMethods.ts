import { db } from "./createdb";
import { initializeDatabase } from "./initializeSchema";

type Ride = {
    id: string;
    start_time: string;
    end_time: string | null;
    title: string;
    description: string | null;
    synced: boolean;
}

type RideData = {
    rideId: string;
    timestamp: number;
    latitude: number;
    longitude: number;
    altitude: number;
}

export async function insertRide(ride: Ride) {
    try {
        await initializeDatabase();
        
        if (!db) {
            throw new Error('Database not initialized');
        }

        await db.runAsync(
            'INSERT INTO rides (id, start_time, end_time, title, description, synced) VALUES (?, ?, ?, ?, ?, ?)',
            [ride.id, ride.start_time, ride.end_time, ride.title, ride.description, ride.synced ? 1 : 0]
        );
        
        console.log('Ride inserted successfully:', ride.id);
    } catch (error) {
        console.error('Failed to insert ride:', error);
        throw error;
    }
}

export async function updateRide(ride: Ride) {
    try {
        await initializeDatabase();
        
        if (!db) {
            throw new Error('Database not initialized');
        }

        await db.runAsync(
            'UPDATE rides SET end_time = ?, synced = ? WHERE id = ?',
            [ride.end_time, ride.synced ? 1 : 0, ride.id]
        );
        
        console.log('Ride updated successfully:', ride.id);
    } catch (error) {
        console.error('Failed to update ride:', error);
        throw error;
    }
}

export async function insertRideData(gpsPoints: RideData[]) {
    try {
        await initializeDatabase();
        
        if (!db) {
            throw new Error('Database not initialized');
        }

        // Use transaction for better performance with multiple inserts
        await db.withTransactionAsync(async () => {
            for (const point of gpsPoints) {
                await db!.runAsync(
                    'INSERT INTO ride_data (ride_id, timestamp, latitude, longitude, altitude) VALUES (?, ?, ?, ?, ?)',
                    [point.rideId, point.timestamp, point.latitude, point.longitude, point.altitude]
                );
            }
        });

        console.log(`Inserted ${gpsPoints.length} GPS points successfully`);
    } catch (error) {
        console.error('Failed to insert ride data:', error);
        throw error;
    }
}

export async function startNewRide(title: string = 'New Ride'): Promise<string | null> {
    try {
        await initializeDatabase();
        
        if (!db) {
            console.error('Database not initialized');
            return null;
        }

        const rideId = `ride_${Date.now()}`;
        
        await db.runAsync(
            'INSERT INTO rides (id, start_time, end_time, title, description, synced) VALUES (?, ?, ?, ?, ?, ?)',
            [rideId, new Date().toISOString(), null, title, null, 0]
        );

        console.log('New ride started:', rideId);
        return rideId;
    } catch (error) {
        console.error('Failed to start new ride:', error);
        return null;
    }
}

export async function endRide(rideId: string): Promise<boolean> {
    try {
        await initializeDatabase();
        
        if (!db) {
            console.error('Database not initialized');
            return false;
        }

        await db.runAsync(
            'UPDATE rides SET end_time = ?, synced = ? WHERE id = ?',
            [new Date().toISOString(), 0, rideId]
        );

        console.log('Ride ended successfully:', rideId);
        return true;
    } catch (error) {
        console.error('Failed to end ride:', error);
        return false;
    }
}

export async function getAllRides(): Promise<Ride[]> {
    try {
        await initializeDatabase();
        
        if (!db) {
            console.error('Database not initialized');
            return [];
        }

        const result = await db.getAllAsync('SELECT * FROM rides ORDER BY start_time DESC');
        
        return result.map((row: any) => ({
            id: row.id,
            start_time: row.start_time,
            end_time: row.end_time,
            title: row.title,
            description: row.description,
            synced: Boolean(row.synced)
        }));
    } catch (error) {
        console.error('Failed to get all rides:', error);
        return [];
    }
}

export async function getRideData(rideId: string): Promise<RideData[]> {
    try {
        await initializeDatabase();
        
        if (!db) {
            console.error('Database not initialized');
            return [];
        }

        const result = await db.getAllAsync(
            'SELECT * FROM ride_data WHERE ride_id = ? ORDER BY timestamp ASC',
            [rideId]
        );
        
        return result.map((row: any) => ({
            rideId: row.ride_id,
            timestamp: row.timestamp,
            latitude: row.latitude,
            longitude: row.longitude,
            altitude: row.altitude
        }));
    } catch (error) {
        console.error('Failed to get ride data:', error);
        return [];
    }
}

export async function deleteRide(rideId: string): Promise<boolean> {
    try {
        await initializeDatabase();
        
        if (!db) {
            console.error('Database not initialized');
            return false;
        }

        await db.withTransactionAsync(async () => {
            // Delete ride data first (due to foreign key constraint)
            await db!.runAsync('DELETE FROM ride_data WHERE ride_id = ?', [rideId]);
            
            // Delete the ride
            await db!.runAsync('DELETE FROM rides WHERE id = ?', [rideId]);
        });
        
        console.log('Ride deleted successfully:', rideId);
        return true;
    } catch (error) {
        console.error('Failed to delete ride:', error);
        return false;
    }
}

export async function markRideAsSynced(rideId: string): Promise<boolean> {
    try {
        await initializeDatabase();
        
        if (!db) {
            console.error('Database not initialized');
            return false;
        }

        await db.runAsync('UPDATE rides SET synced = 1 WHERE id = ?', [rideId]);
        
        console.log('Ride marked as synced:', rideId);
        return true;
    } catch (error) {
        console.error('Failed to mark ride as synced:', error);
        return false;
    }
}

export async function getUnsyncedRides(): Promise<Ride[]> {
    try {
        await initializeDatabase();
        
        if (!db) {
            console.error('Database not initialized');
            return [];
        }

        const result = await db.getAllAsync('SELECT * FROM rides WHERE synced = 0 ORDER BY start_time DESC');
        
        return result.map((row: any) => ({
            id: row.id,
            start_time: row.start_time,
            end_time: row.end_time,
            title: row.title,
            description: row.description,
            synced: Boolean(row.synced)
        }));
    } catch (error) {
        console.error('Failed to get unsynced rides:', error);
        return [];
    }
}

export async function getRideCount(): Promise<number> {
    try {
        await initializeDatabase();
        
        if (!db) {
            console.error('Database not initialized');
            return 0;
        }

        const result = await db.getFirstAsync('SELECT COUNT(*) as count FROM rides');
        return (result as any)?.count || 0;
    } catch (error) {
        console.error('Failed to get ride count:', error);
        return 0;
    }
}

export async function getLocationPointsCount(rideId?: string): Promise<number> {
    try {
        await initializeDatabase();
        
        if (!db) {
            console.error('Database not initialized');
            return 0;
        }

        let query = 'SELECT COUNT(*) as count FROM ride_data';
        let params: any[] = [];
        
        if (rideId) {
            query += ' WHERE ride_id = ?';
            params = [rideId];
        }

        const result = await db.getFirstAsync(query, params);
        return (result as any)?.count || 0;
    } catch (error) {
        console.error('Failed to get location points count:', error);
        return 0;
    }
}

// Utility function to clean up old data (optional)
export async function cleanupOldRides(daysOld: number = 30): Promise<number> {
    try {
        await initializeDatabase();
        
        if (!db) {
            console.error('Database not initialized');
            return 0;
        }

        const cutoffDate = new Date();
        cutoffDate.setDate(cutoffDate.getDate() - daysOld);
        
        let deletedCount = 0;
        
        await db.withTransactionAsync(async () => {
            // Get rides to delete
            const oldRides = await db!.getAllAsync(
                'SELECT id FROM rides WHERE start_time < ? AND synced = 1',
                [cutoffDate.toISOString()]
            );
            
            // Delete ride data and rides
            for (const ride of oldRides) {
                await db!.runAsync('DELETE FROM ride_data WHERE ride_id = ?', [(ride as any).id]);
                await db!.runAsync('DELETE FROM rides WHERE id = ?', [(ride as any).id]);
                deletedCount++;
            }
        });
        
        console.log(`Cleaned up ${deletedCount} old rides`);
        return deletedCount;
    } catch (error) {
        console.error('Failed to cleanup old rides:', error);
        return 0;
    }
}

