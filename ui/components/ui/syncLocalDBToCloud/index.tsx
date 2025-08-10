import { RideService } from "@/api/services/rideService";
import { Ride } from "@/types/localDB"; 
import { useState, useEffect } from "react";
import { Text, View } from "react-native";
import { Button } from "../button";
import api from "@/api/axios/axios-api";

export const SyncLocalDBToCloud = () => {
    const [myRides, setMyRides] = useState<Ride[]>([]);

    useEffect(() => {
        try {
            RideService.getInstance().getAllRides().then((rides) => {
                setMyRides(rides);
            });
        } catch (error) {
        console.error('Error syncing local DB to cloud:', error);
        throw error;
        }
    }, []);

    return (<View>
        <Text>You have {myRides.length} rides that are unsynced</Text>
        <Button onPress={handleSync} className="bg-white"><Text>Sync now</Text></Button>
        <Button onPress={() => RideService.getInstance().deleteAllRides()} className="bg-white"><Text>Delete all rides</Text></Button>
    </View>)
}

const handleSync = async () => {
    try {
        const rideService = RideService.getInstance();
        const rides = await rideService.getAllRides();

        const syncObject = await Promise.all(
            rides.map(async (ride) => ({
                ...ride,
                rideData: await rideService.getRideData(ride.id)
            }))
        );

        const response = await api.post('/ride/sync', syncObject);

        if (response.status !== 200) {
            throw new Error('Failed to sync rides');
        }

        await rideService.deleteAllRides();
        console.log('All unsynced rides have been synced successfully.');

    } catch (error) {
        console.error('Error during sync:', error);
    }
};