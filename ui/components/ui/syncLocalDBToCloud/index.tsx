import { RideService } from "@/api/services/rideService";
import { Ride } from "@/types/localDB"; 
import { useState, useEffect } from "react";
import { Text, View } from "react-native";
import { Button } from "../button";
import api from "@/api/axios/axios-api";
import mime from "mime";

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

        for (const ride of rides) {
            const rideData = await rideService.getRideData(ride.id);

            const formData = new FormData();

            // Add ride JSON data
            formData.append("ride", JSON.stringify({
                ride: { ...ride },
                rideData: rideData,
            }));


            if (ride.images && ride.images.length > 0) {
                for (let index = 0; index < ride.images.length; index++) {
                    const uri = ride.images[index];
                    // Get extension from URI
                    const ext = uri.split(".").pop()?.toLowerCase() || "jpg";
                    const mimeType = mime.getType(ext) || "image/jpeg";
                    const fileName = `ride-${ride.id}-file-${index}.${ext}`;

                    formData.append("files", {
                        uri: uri,
                        name: fileName,
                        type: mimeType,
                    } as any);
                }
            }

            // Send multipart form data to your server
            const response = await api.post("/ride/sync", formData, {
                headers: {
                    "Content-Type": "multipart/form-data",
                },
            });

            if (response.status !== 200) {
                throw new Error("Failed to sync ride");
            }
        }

        await rideService.deleteAllRides();
        console.log("All unsynced rides have been synced successfully.");
    } catch (error) {
        console.error("Error during sync:", error);
    }
};