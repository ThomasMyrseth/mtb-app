import { RideService } from "@/api/services/rideService";
import { Ride } from "@/types/localDB"; 
import React, { useState, useEffect } from "react";
import { Text, View, Alert, Modal, TextInput, TouchableOpacity } from "react-native";
import { Button, ButtonText } from "../button";
import { VStack } from "../vstack";
import { HStack } from "../hstack";
import { Heading } from "../heading";
import { Spinner } from "../spinner";
import { ConfirmationModal } from "../confirmationModal";
import { BlurView } from 'expo-blur';
import { Cloud, CloudOff, Trash2, CheckCircle, XCircle, X } from "lucide-react-native";
import api from "@/api/axios/axios-api";
import mime from "mime";

type SyncStatus = 'idle' | 'syncing' | 'success' | 'error';
type DeleteStatus = 'idle' | 'deleting' | 'success' | 'error';

interface PendingTrailData {
    ride: Ride;
    rideData: any[];
    coordinates: number[][];
    newTrail?: NewTrailData | null;
}

interface NewTrailData {
    name: string;
    description: string;
    difficulty: 'easy' | 'moderate' | 'hard';
    style: 'xc' | 'enduro' | 'dh' | 'hiking' | 'mtb';
    coordinates: number[][];
}

export const SyncLocalDBToCloud = () => {
    const [myRides, setMyRides] = useState<Ride[]>([]);
    const [loading, setLoading] = useState(true);
    const [syncStatus, setSyncStatus] = useState<SyncStatus>('idle');
    const [deleteStatus, setDeleteStatus] = useState<DeleteStatus>('idle');
    const [showDeleteModal, setShowDeleteModal] = useState(false);
    const [statusMessage, setStatusMessage] = useState<string>('');
    
    // New trail modal state
    const [showNewTrailModal, setShowNewTrailModal] = useState(false);
    const [pendingTrailData, setPendingTrailData] = useState<PendingTrailData | null>(null);
    const [trailCreationLoading, setTrailCreationLoading] = useState(false);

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

                // Convert rideData to coordinates format for trail detection
                const coordinates: number[][] = rideData.map(point => [
                    point.longitude, 
                    point.latitude
                ]);

                // Check if this is a new trail using the updated API
                if (coordinates.length >= 1) {
                    try {
                        const detectionResponse = await api.post('/trails/detect', {
                            ride_coordinates: coordinates,
                            buffer_meters: 5000
                        });
                        
                        const numberOfMatches = detectionResponse.data.count || 0;
                        
                        if (numberOfMatches === 0) {
                            // Show modal for new trail creation
                            setPendingTrailData({ ride, rideData, coordinates, newTrail: null });
                            setShowNewTrailModal(true);
                            setSyncStatus('idle');
                            setStatusMessage('New trail detected. Please provide trail information.');
                            return; // Stop sync process until user handles the modal
                        }
                    } catch (detectionError) {
                        console.warn('Trail detection failed, continuing with sync:', detectionError);
                    }
                }

                // Sync ride without new trail data
                await syncSingleRide(ride, rideData, null);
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

    const syncSingleRide = async (ride: Ride, rideData: any[], newTrail: NewTrailData | null) => {
        const formData = new FormData();

        // Add ride JSON data with newTrail field
        formData.append("ride", JSON.stringify({
            ride: { ...ride },
            rideData: rideData,
            newTrail: newTrail
        }));

        if (ride.images && ride.images.length > 0) {
            for (let index = 0; index < ride.images.length; index++) {
                const uri = ride.images[index];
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

        // Send to /ride/sync endpoint
        const response = await api.post("/ride/sync", formData, {
            headers: {
                "Content-Type": "multipart/form-data",
            },
        });

        if (response.status !== 200) {
            throw new Error("Failed to sync ride");
        }
    };

    const handleTrailSubmit = async (trailData: NewTrailData) => {
        try {
            setTrailCreationLoading(true);
            
            setShowNewTrailModal(false);
            setStatusMessage('Syncing ride with new trail...');
            
            // Sync the ride with the new trail data (backend will create trail)
            if (pendingTrailData) {
                await syncSingleRide(pendingTrailData.ride, pendingTrailData.rideData, trailData);
                setPendingTrailData(null);
                
                // Continue with remaining rides
                await continueSync();
            }
        } catch (error) {
            console.error('Error syncing ride with trail:', error);
            setSyncStatus('error');
            setStatusMessage('Failed to sync ride with trail. Please try again.');
        } finally {
            setTrailCreationLoading(false);
        }
    };

    const handleTrailSkip = async () => {
        try {
            setShowNewTrailModal(false);
            setStatusMessage('Continuing sync without trail...');
            
            // Sync the ride without trail data
            if (pendingTrailData) {
                await syncSingleRide(pendingTrailData.ride, pendingTrailData.rideData, null);
                setPendingTrailData(null);
                
                // Continue with remaining rides
                await continueSync();
            }
        } catch (error) {
            console.error('Error continuing sync:', error);
            setSyncStatus('error');
            setStatusMessage('Failed to continue sync. Please try again.');
        }
    };

    const continueSync = async () => {
        try {
            setSyncStatus('syncing');
            setStatusMessage('Completing sync...');
            
            // All rides have been processed, clean up
            await RideService.getInstance().deleteAllRides();
            setSyncStatus('success');
            setStatusMessage('Successfully synced all rides to cloud');
            await loadRides();
            
            setTimeout(() => {
                setSyncStatus('idle');
                setStatusMessage('');
            }, 3000);
        } catch (error) {
            console.error("Error completing sync:", error);
            setSyncStatus('error');
            setStatusMessage('Failed to complete sync. Please try again.');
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

            {/* New Trail Modal */}
            {pendingTrailData && (
                <NewTrailModal
                    visible={showNewTrailModal}
                    onClose={handleTrailSkip}
                    onSubmit={handleTrailSubmit}
                    rideName={pendingTrailData.ride.title}
                    coordinates={pendingTrailData.coordinates}
                    loading={trailCreationLoading}
                />
            )}
        </>
    );
}

interface NewTrailModalProps {
    visible: boolean;
    onClose: () => void;
    onSubmit: (trailData: NewTrailData) => void;
    rideName: string;
    coordinates: number[][];
    loading?: boolean;
}

const NewTrailModal: React.FC<NewTrailModalProps> = ({ 
    visible, 
    onClose, 
    onSubmit, 
    rideName, 
    coordinates,
    loading = false 
}) => {
    const [name, setName] = useState('');
    const [description, setDescription] = useState('');
    const [difficulty, setDifficulty] = useState<'easy' | 'moderate' | 'hard'>('moderate');
    const [style, setStyle] = useState<'xc' | 'enduro' | 'dh' | 'hiking' | 'mtb'>('mtb');

    // Reset form when modal closes
    useEffect(() => {
        if (!visible) {
            setName('');
            setDescription('');
            setDifficulty('moderate');
            setStyle('mtb');
        } else {
            // Pre-populate with ride name as suggestion
            setName(rideName || '');
        }
    }, [visible, rideName]);

    const handleSubmit = () => {
        if (!name.trim()) {
            Alert.alert('Error', 'Trail name is required');
            return;
        }

        onSubmit({
            name: name.trim(),
            description: description.trim(),
            difficulty,
            style,
            coordinates
        });
    };

    const difficultyOptions: Array<{value: 'easy' | 'moderate' | 'hard', label: string, color: string}> = [
        { value: 'easy', label: 'Easy', color: '#22c55e' },
        { value: 'moderate', label: 'Moderate', color: '#eab308' },
        { value: 'hard', label: 'Hard', color: '#ef4444' }
    ];

    const styleOptions: Array<{value: 'xc' | 'enduro' | 'dh' | 'hiking' | 'mtb', label: string}> = [
        { value: 'xc', label: 'Cross Country' },
        { value: 'enduro', label: 'Enduro' },
        { value: 'dh', label: 'Downhill' },
        { value: 'hiking', label: 'Hiking' },
        { value: 'mtb', label: 'Mountain Bike' }
    ];

    return (
        <Modal
            visible={visible}
            transparent
            animationType="fade"
            statusBarTranslucent
        >
            <View className="flex-1 bg-black/50 justify-center items-center p-4">
                <BlurView
                    intensity={80}
                    tint="light"
                    className="w-full max-w-md rounded-2xl overflow-hidden"
                >
                    <View className="p-6">
                        {/* Header */}
                        <HStack className="justify-between items-center mb-4">
                            <Heading size="xl" className="font-bold">New Trail Found</Heading>
                            <TouchableOpacity onPress={onClose} className="p-1">
                                <X size={24} color="#666" />
                            </TouchableOpacity>
                        </HStack>

                        <Text className="text-gray-600 mb-6">
                            This ride doesnt match any existing trails. Help the community by adding trail information!
                        </Text>

                        <VStack className="gap-4">
                            {/* Trail Name */}
                            <VStack className="gap-2">
                                <Text className="font-medium">Trail Name *</Text>
                                <TextInput
                                    value={name}
                                    onChangeText={setName}
                                    placeholder="Enter trail name"
                                    className="bg-white border border-gray-300 rounded-lg px-3 py-3 text-base"
                                    autoFocus
                                />
                            </VStack>

                            {/* Description */}
                            <VStack className="gap-2">
                                <Text className="font-medium">Description</Text>
                                <TextInput
                                    value={description}
                                    onChangeText={setDescription}
                                    placeholder="Optional description"
                                    multiline
                                    numberOfLines={3}
                                    className="bg-white border border-gray-300 rounded-lg px-3 py-3 text-base"
                                    style={{ textAlignVertical: 'top' }}
                                />
                            </VStack>

                            {/* Difficulty */}
                            <VStack className="gap-2">
                                <Text className="font-medium">Difficulty</Text>
                                <HStack className="gap-2 flex-wrap">
                                    {difficultyOptions.map((option) => (
                                        <TouchableOpacity
                                            key={option.value}
                                            onPress={() => setDifficulty(option.value)}
                                            className={`px-4 py-2 rounded-full border ${
                                                difficulty === option.value 
                                                    ? 'border-blue-500 bg-blue-50' 
                                                    : 'border-gray-300 bg-white'
                                            }`}
                                        >
                                            <Text className={`text-sm font-medium ${
                                                difficulty === option.value ? 'text-blue-700' : 'text-gray-700'
                                            }`}>
                                                {option.label}
                                            </Text>
                                        </TouchableOpacity>
                                    ))}
                                </HStack>
                            </VStack>

                            {/* Style */}
                            <VStack className="gap-2">
                                <Text className="font-medium">Trail Type</Text>
                                <HStack className="gap-2 flex-wrap">
                                    {styleOptions.map((option) => (
                                        <TouchableOpacity
                                            key={option.value}
                                            onPress={() => setStyle(option.value)}
                                            className={`px-4 py-2 rounded-full border ${
                                                style === option.value 
                                                    ? 'border-blue-500 bg-blue-50' 
                                                    : 'border-gray-300 bg-white'
                                            }`}
                                        >
                                            <Text className={`text-sm font-medium ${
                                                style === option.value ? 'text-blue-700' : 'text-gray-700'
                                            }`}>
                                                {option.label}
                                            </Text>
                                        </TouchableOpacity>
                                    ))}
                                </HStack>
                            </VStack>

                            {/* Action Buttons */}
                            <HStack className="gap-3 mt-4">
                                <Button 
                                    variant="outline"
                                    onPress={onClose}
                                    className="flex-1"
                                    disabled={loading}
                                >
                                    <ButtonText>Skip</ButtonText>
                                </Button>
                                
                                <Button 
                                    onPress={handleSubmit}
                                    className="flex-1 bg-blue-600"
                                    disabled={loading || !name.trim()}
                                >
                                    <HStack className="items-center gap-2">
                                        {loading && <Spinner size="small" color="white" />}
                                        <ButtonText className="text-white">
                                            {loading ? 'Creating...' : 'Create Trail'}
                                        </ButtonText>
                                    </HStack>
                                </Button>
                            </HStack>
                        </VStack>
                    </View>
                </BlurView>
            </View>
        </Modal>
    );
};

