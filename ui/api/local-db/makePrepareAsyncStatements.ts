import { db } from './createdb';


export async function makePrepareAsyncStatements() {
    try {
        const rideDataStatement = await db.prepareAsync(
            `
                INSERT INTO ride_data (ride_id, timestamp, latitude, longitude, altitude)
                VALUES (?, ?, ?, ?, ?)
            `)

        const ridesStatement = await db.prepareAsync(`
                INSERT INTO rides (id, start_time, end_time, title, description, synced)
                VALUES (?, ?, ?, ?, ?, ?)
            `)

        const updateRideStatement = await db.prepareAsync(
            `
                UPDATE rides
                SET end_time = ?, synced = ?
                WHERE id = ?
            `
        )

        return {
            rideDataStatement,
            ridesStatement,
            updateRideStatement
        };
    } catch (error) {
        console.error('Error preparing rides insert statement:', error);
        throw error;
    }
}
