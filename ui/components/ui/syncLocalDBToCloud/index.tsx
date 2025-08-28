import { RideService } from "@/api/services/rideService";
import { Ride } from "@/types/localDB"; 
import { useState, useEffect } from "react";
import { Text, View, Alert } from "react-native";
import { Button, ButtonText } from "../button";
import { VStack } from "../vstack";
import { HStack } from "../hstack";
import { Heading } from "../heading";
import { Spinner } from "../spinner";
import { ConfirmationModal } from "../confirmationModal";
import { BlurView } from 'expo-blur';
import { Cloud, CloudOff, Trash2, CheckCircle, XCircle } from "lucide-react-native";
import api from "@/api/axios/axios-api";
import mime from "mime";

type SyncStatus = 'idle' | 'syncing' | 'success' | 'error';
type DeleteStatus = 'idle' | 'deleting' | 'success' | 'error';

export const SyncLocalDBToCloud = () => {
    const [myRides, setMyRides] = useState<Ride[]>([]);
    const [loading, setLoading] = useState(true);
    const [syncStatus, setSyncStatus] = useState<SyncStatus>('idle');
    const [deleteStatus, setDeleteStatus] = useState<DeleteStatus>('idle');
    const [showDeleteModal, setShowDeleteModal] = useState(false);
    const [statusMessage, setStatusMessage] = useState<string>('');

    const loadRides = async () => {
        try {
            setLoading(true);
            const rides = await RideService.getInstance().getAllRides();
            setMyRides(rides);
        } catch (error) {
            console.error('Error loading local rides:', error);
            setStatusMessage('Failed to load local rides');
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => {
        loadRides();
    }, []);

    // Don't render if no unsynced rides and not loading
    if (!loading && myRides.length === 0) {
        return null;
    }

    // Show loading state
    if (loading) {
        return (
            <BlurView
                intensity={70}
                tint="default"
                blurReductionFactor={6}
                className="m-4 p-4 rounded-xl overflow-hidden"
            >
                <HStack className="items-center gap-3">
                    <Spinner size="small" />
                    <Text className="text-gray-600">Checking for unsynced rides...</Text>
                </HStack>
            </BlurView>
        );
    }

    const handleSync = async () => {
        try {
            setSyncStatus('syncing');
            setStatusMessage('Syncing rides to cloud...');
            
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
            setSyncStatus('success');
            setStatusMessage(`Successfully synced ${rides.length} ride${rides.length !== 1 ? 's' : ''} to cloud`);
            await loadRides(); // Refresh the list
            
            // Clear success message after 3 seconds
            setTimeout(() => {
                setSyncStatus('idle');
                setStatusMessage('');
            }, 3000);
        } catch (error) {
            console.error("Error during sync:", error);
            setSyncStatus('error');
            setStatusMessage('Failed to sync rides. Please try again.');
        }
    };

    const handleDeleteConfirm = async () => {
        try {
            setDeleteStatus('deleting');
            await RideService.getInstance().deleteAllRides();
            setDeleteStatus('success');
            setStatusMessage('All local rides deleted successfully');
            await loadRides(); // Refresh the list
            setShowDeleteModal(false);
            
            // Clear success message after 3 seconds
            setTimeout(() => {
                setDeleteStatus('idle');
                setStatusMessage('');
            }, 3000);
        } catch (error) {
            console.error('Error deleting rides:', error);
            setDeleteStatus('error');
            setStatusMessage('Failed to delete rides');
            setShowDeleteModal(false);
        }
    };

    return (
        <>
            <BlurView
                intensity={70}
                tint="default"
                blurReductionFactor={6}
                className="m-4 p-6 rounded-xl overflow-hidden"
            >
                <VStack className="gap-4">
                    {/* Header */}
                    <HStack className="items-center gap-3">
                        <View className="bg-orange-100 p-2 rounded-full">
                            <CloudOff size={20} color="#f97316" />
                        </View>
                        <VStack className="flex-1">
                            <Heading size="lg" className="font-bold">
                                Unsynced Rides
                            </Heading>
                            <Text className="text-gray-600 text-sm">
                                {myRides.length} ride{myRides.length !== 1 ? 's' : ''} waiting to sync
                            </Text>
                        </VStack>
                    </HStack>

                    {/* Status Message */}
                    {statusMessage && (
                        <HStack className="items-center gap-2 p-3 bg-gray-100 rounded-lg">
                            {(syncStatus === 'success' || deleteStatus === 'success') && (
                                <CheckCircle size={16} color="#22c55e" />
                            )}
                            {(syncStatus === 'error' || deleteStatus === 'error') && (
                                <XCircle size={16} color="#ef4444" />
                            )}
                            <Text className={`text-sm ${
                                (syncStatus === 'success' || deleteStatus === 'success') ? 'text-green-700' :
                                (syncStatus === 'error' || deleteStatus === 'error') ? 'text-red-700' :
                                'text-gray-700'
                            }`}>
                                {statusMessage}
                            </Text>
                        </HStack>
                    )}

                    {/* Action Buttons */}
                    <HStack className="gap-3">
                        <Button 
                            onPress={handleSync}
                            disabled={syncStatus === 'syncing' || deleteStatus === 'deleting'}
                            className="flex-1 bg-blue-600"
                        >
                            <HStack className="items-center gap-2">
                                {syncStatus === 'syncing' ? (
                                    <Spinner size="small" color="white" />
                                ) : (
                                    <Cloud size={16} color="white" />
                                )}
                                <ButtonText className="text-white">
                                    {syncStatus === 'syncing' ? 'Syncing...' : 'Sync Now'}
                                </ButtonText>
                            </HStack>
                        </Button>

                        <Button 
                            variant="outline"
                            onPress={() => setShowDeleteModal(true)}
                            disabled={syncStatus === 'syncing' || deleteStatus === 'deleting'}
                            className="border-red-300"
                        >
                            <HStack className="items-center gap-2">
                                <Trash2 size={16} color="#ef4444" />
                                <ButtonText className="text-red-600">Delete</ButtonText>
                            </HStack>
                        </Button>
                    </HStack>

                    {/* Help Text */}
                    <Text className="text-xs text-gray-500 leading-4">
                        Sync uploads your rides to the cloud. Delete removes them from your device permanently.
                    </Text>
                </VStack>
            </BlurView>

            {/* Confirmation Modal */}
            <ConfirmationModal
                visible={showDeleteModal}
                onClose={() => setShowDeleteModal(false)}
                onConfirm={handleDeleteConfirm}
                title="Delete All Rides"
                description={`Are you sure you want to delete all ${myRides.length} unsynced ride${myRides.length !== 1 ? 's' : ''}? This action cannot be undone.`}
                confirmButtonText="Delete All"
                cancelButtonText="Cancel"
                isDestructive={true}
                loading={deleteStatus === 'deleting'}
            />
        </>
    );
}

