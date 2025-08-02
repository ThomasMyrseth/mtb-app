type Ride = {
    id: string;
    start_time: string;
    end_time: string | null;
    title: string;
    description: string | null;
    synced: boolean;
}


export async function insertRide(ridesStatement :any, ride: Ride) {

    await ridesStatement.executeAsync(ride.id, ride.start_time, ride.end_time, ride.title, ride.description, ride.synced);
    // await ridesStatement.finalizeAsync(); //close the statement after execution
}

export async function updateRide(updateRideStatement :any, ride: Ride) {
    await updateRideStatement.executeAsync(ride.end_time, ride.synced, ride.id);
    // await updateRideStatement.finalizeAsync(); //close the statement after execution
}


type RideData = {
    rideId: string;
    timestamp: number;
    latitude: number;
    longitude: number;
    altitude: number;
}

export async function insertRideData(rideDataStatement :any, gpsPoints :RideData[]) {
    await rideDataStatement.execAsync(gpsPoints.map(point => [
        point.rideId,
        point.timestamp,
        point.latitude,
        point.longitude,
        point.altitude
    ]));

    // await rideDataStatement.finalizeAsync(); //close the statement after execution
    //dont finalize here, as we might want to reuse the statement for multiple inserts
}

export async function finalizeStatements(rideDataStatement: any, ridesStatement: any, updateRideStatement: any) {
    await rideDataStatement.finalizeAsync();
    await ridesStatement.finalizeAsync();
    await updateRideStatement.finalizeAsync();
}