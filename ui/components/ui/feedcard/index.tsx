import { VStack } from "../vstack";
import { HStack } from "../hstack";
import { Divider } from "../divider";
import { Avatar, AvatarFallbackText, AvatarImage } from "../avatar";
import { Image } from "../image";
import { calculateSpeed } from "./calculateSpeed";
import { processChartData } from "./processChartData";
import { Text } from "../text";
import { Heading } from "../heading";
import { BlurView } from 'expo-blur';
import { ScrollView, View, TouchableOpacity, ActivityIndicator } from "react-native";
import { Heart, LocateIcon } from "lucide-react-native";
import { RideData } from "@/types/rideData";
import { Trail } from "@/types/post";
import { MapBox } from "../map/mapBox";
import { ElevationChart, SpeedChart } from "../charts";
import { useState, useEffect } from "react";
import { useLikeActions } from "@/hooks/data/fetch/useLikeActions";
import { useUserContext } from "@/app/context/userContext";
import { usePageBufferContext } from "@/components/PageBuffer";

interface PostProps {
  id: string;
  firstname: string;
  lastname: string;
  title: string;
  description: string;
  profileImageUrl: string;
  imageUrls: string[];
  location: string;
  speed: number;
  bestSpeed: number;
  likes?: number;
  rideData: RideData[];
  trails?: Trail[];
  userId?: string;
}


export function FeedCard({
    id,
    firstname,
    lastname,
    title,
    description,
    profileImageUrl,
    imageUrls,
    location,
    likes = 0,
    rideData,
    trails = [],
    userId
}: PostProps) {
    const [showSpeed, setShowSpeed] = useState(false);
    const [showElevation, setShowElevation] = useState(false);
    const [imageLoadingStates, setImageLoadingStates] = useState<{[key: number]: boolean}>({});
    const [imageErrors, setImageErrors] = useState<{[key: number]: boolean}>({});
    const [isLiked, setIsLiked] = useState(false);
    const [likeCount, setLikeCount] = useState(likes);
    const [, avgSpeed, maxSpeed] = calculateSpeed(rideData);
    const chartData = processChartData(rideData);
    
    const { user } = useUserContext();
    const { toggleLike, checkLikeStatus, loading: likeLoading } = useLikeActions();
    const { setCurrentPage } = usePageBufferContext();

    const handleImageLoad = (index: number) => {
        setImageLoadingStates(prev => ({ ...prev, [index]: false }));
    };

    const handleImageError = (index: number) => {
        setImageLoadingStates(prev => ({ ...prev, [index]: false }));
        setImageErrors(prev => ({ ...prev, [index]: true }));
    };

    const handleImageLoadStart = (index: number) => {
        setImageLoadingStates(prev => ({ ...prev, [index]: true }));
    };

    const handleLike = async () => {
        if (!user || likeLoading) return;
        
        // Optimistic update
        const newLikedState = !isLiked;
        setIsLiked(newLikedState);
        setLikeCount(prev => newLikedState ? prev + 1 : prev - 1);
        
        try {
            await toggleLike(id, isLiked);
        } catch (error) {
            // Revert optimistic update on error
            setIsLiked(isLiked);
            setLikeCount(likes);
            console.error('Failed to toggle like:', error);
        }
    };

    const handleProfilePress = () => {
        if (!userId) return;
        
        if (userId === user?.id) {
            // Navigate to own profile page
            setCurrentPage('profile');
        } else {
            // Navigate to other user's profile
            setCurrentPage('userProfile', { userId });
        }
    };

    // Check like status on component mount
    useEffect(() => {
        const checkStatus = async () => {
            if (user && id) {
                try {
                    const status = await checkLikeStatus(id, user.id);
                    setIsLiked(status);
                } catch (error) {
                    console.error('Failed to check like status:', error);
                }
            }
        };
        
        checkStatus();
    }, [id, user]);

    return (
        <BlurView
            intensity={70}
            tint="default"
            blurReductionFactor={6}
            className="m-4 p-4 rounded-xl overflow-hidden"
        >
            <VStack className="items-start gap-2 w-full">

                <TouchableOpacity 
                    className="flex flex-row items-center gap-4"
                    onPress={handleProfilePress}
                    disabled={!userId}
                >
                    <Avatar size="md">
                        <AvatarFallbackText>
                            {firstname.charAt(0).toUpperCase()}{lastname.charAt(0).toUpperCase()}
                        </AvatarFallbackText>
                        {profileImageUrl && <AvatarImage source={{ uri: profileImageUrl }} />}
                    </Avatar>

                    <Heading className="text-lg font-bold">{firstname} {lastname}</Heading>
                </TouchableOpacity>

                <Heading size="3xl">{title}</Heading>
                <Text className="flex flex-rowtext-sm text-white items-center justify-center"><LocateIcon/>{location}</Text>
                <Text className="text-sm text-white">{description}</Text>

                {/* Trail Information Section */}
                {trails && trails.length > 0 && (
                    <View className="w-full bg-black/30 backdrop-blur-sm rounded-xl p-3 mt-2">
                        <Text className="text-xs text-white/70 font-medium mb-2">
                            {trails.length === 1 ? 'Detected Trail' : `Detected Trails (${trails.length})`}
                        </Text>
                        {trails.slice(0, 3).map((trail, index) => (
                            <View key={trail.id} className="mb-2 last:mb-0">
                                <HStack className="justify-between items-center">
                                    <VStack className="flex-1">
                                        <Text className="text-white font-medium text-sm">{trail.name}</Text>
                                        <HStack className="gap-2 mt-1">
                                            <View className={`px-2 py-1 rounded-full ${
                                                trail.difficulty.toLowerCase() === 'easy' ? 'bg-green-500/80' :
                                                trail.difficulty.toLowerCase() === 'moderate' ? 'bg-yellow-500/80' :
                                                trail.difficulty.toLowerCase() === 'hard' ? 'bg-red-500/80' :
                                                'bg-gray-500/80'
                                            }`}>
                                                <Text className="text-white text-xs font-medium">
                                                    {trail.difficulty.charAt(0).toUpperCase() + trail.difficulty.slice(1)}
                                                </Text>
                                            </View>
                                            <View className="px-2 py-1 rounded-full bg-blue-500/80">
                                                <Text className="text-white text-xs font-medium">
                                                    {trail.style.toUpperCase()}
                                                </Text>
                                            </View>
                                        </HStack>
                                    </VStack>
                                </HStack>
                            </View>
                        ))}
                        {trails.length > 3 && (
                            <Text className="text-xs text-white/60 mt-1">
                                +{trails.length - 3} more trails
                            </Text>
                        )}
                    </View>
                )}

                {imageUrls && imageUrls.length > 0 && <ScrollView 
                    horizontal
                    showsHorizontalScrollIndicator={false}  
                    contentContainerStyle={{
                        flexDirection: "row",
                        gap: 8, // adjust as needed
                    }}
                    removeClippedSubviews={true}
                    pagingEnabled={false}
            >
                    {imageUrls.filter(url => url && url.trim()).map((imageUrl, index) => {
                        const isLoading = imageLoadingStates[index] || false;
                        const hasError = imageErrors[index] || false;
                        
                        return (
                            <View key={`${id}-image-${index}`} className="relative w-48 h-96 rounded-lg overflow-hidden bg-gray-200">
                                {!hasError ? (
                                    <Image
                                        source={{ uri: imageUrl }}
                                        className="w-full h-full object-cover"
                                        alt="Feed image"
                                        onLoadStart={() => handleImageLoadStart(index)}
                                        onLoad={() => handleImageLoad(index)}
                                        onError={() => handleImageError(index)}
                                    />
                                ) : (
                                    <View className="w-full h-full bg-gray-300 items-center justify-center">
                                        <Text className="text-gray-500 text-sm">Failed to load</Text>
                                    </View>
                                )}
                                {isLoading && (
                                    <View className="absolute inset-0 bg-gray-200 items-center justify-center">
                                        <ActivityIndicator size="small" color="#666" />
                                    </View>
                                )}
                            </View>
                        );
                    })}
                </ScrollView>
                }

                {/* Combined Stats in Opacity Bubble */}
                {rideData && rideData.length > 1 && (
                    <View className="w-full bg-black/20 backdrop-blur-sm rounded-xl p-4 mt-3">
                        {/* Distance & Time Row */}
                        <HStack className="justify-between mb-3">
                            <VStack className="items-center">
                                <Text className="text-xs text-white/70">Distance</Text>
                                <Text className="text-sm font-medium text-white">
                                    {chartData.totalDistance > 1000 
                                        ? `${(chartData.totalDistance / 1000).toFixed(1)}km`
                                        : `${Math.round(chartData.totalDistance)}m`
                                    }
                                </Text>
                            </VStack>
                            <VStack className="items-center">
                                <Text className="text-xs text-white/70">Time</Text>
                                <Text className="text-sm font-medium text-white">
                                    {avgSpeed > 0 ? 
                                        (() => {
                                            const totalTime = (chartData.totalDistance / 1000) / avgSpeed * 3600;
                                            const hours = Math.floor(totalTime / 3600);
                                            const minutes = Math.floor((totalTime % 3600) / 60);
                                            return hours > 0 ? `${hours}h ${minutes}m` : `${minutes}m`;
                                        })() 
                                        : '--'
                                    }
                                </Text>
                            </VStack>
                        </HStack>

                        {/* Speed Stats Row */}
                        <HStack className="justify-between mb-3">
                            <VStack className="items-center">
                                <Text className="text-xs text-white/70">Avg Speed</Text>
                                <Text className="text-sm font-medium text-blue-400">
                                    {avgSpeed.toFixed(1)} km/h
                                </Text>
                            </VStack>
                            <VStack className="items-center">
                                <Text className="text-xs text-white/70">Max Speed</Text>
                                <Text className="text-sm font-medium text-blue-300">
                                    {maxSpeed.toFixed(1)} km/h
                                </Text>
                            </VStack>
                            <VStack className="items-center">
                                <Text className="text-xs text-white/70">Avg Pace</Text>
                                <Text className="text-sm font-medium text-white">
                                    {avgSpeed > 0 ? 
                                        (() => {
                                            const pace = 60 / avgSpeed;
                                            const min = Math.floor(pace);
                                            const sec = Math.round((pace - min) * 60);
                                            return `${min}:${sec.toString().padStart(2, '0')}/km`;
                                        })()
                                        : '--'
                                    }
                                </Text>
                            </VStack>
                        </HStack>

                        {/* Elevation Stats Row */}
                        <HStack className="justify-between">
                            <VStack className="items-center">
                                <Text className="text-xs text-white/70">Elevation ↗</Text>
                                <Text className="text-sm font-medium text-green-400">
                                    +{Math.round(chartData.elevationGain)}m
                                </Text>
                            </VStack>
                            <VStack className="items-center">
                                <Text className="text-xs text-white/70">Elevation ↘</Text>
                                <Text className="text-sm font-medium text-red-400">
                                    -{Math.round(chartData.elevationLoss)}m
                                </Text>
                            </VStack>
                            <VStack className="items-center">
                                <Text className="text-xs text-white/70">Max Elevation</Text>
                                <Text className="text-sm font-medium text-green-300">
                                    {Math.round(Math.max(...chartData.elevationData.datasets[0].data))}m
                                </Text>
                            </VStack>
                        </HStack>
                    </View>
                )}

                {/* Chart Toggle Buttons */}
                {rideData && rideData.length > 1 && (
                    <View className="flex-row gap-2 mt-3">
                        <TouchableOpacity 
                            onPress={() => setShowElevation(!showElevation)}
                            className={`px-3 py-2 rounded-full ${showElevation ? 'bg-green-500/80' : 'bg-white/20'}`}
                        >
                            <Text className="text-white text-sm">Elevation</Text>
                        </TouchableOpacity>
                        <TouchableOpacity 
                            onPress={() => setShowSpeed(!showSpeed)}
                            className={`px-3 py-2 rounded-full ${showSpeed ? 'bg-blue-500/80' : 'bg-white/20'}`}
                        >
                            <Text className="text-white text-sm">Speed</Text>
                        </TouchableOpacity>
                    </View>
                )}
            </VStack>

            {/* Charts Section */}
            {rideData && rideData.length > 1 && (
                <View className="mt-4">
                    {showElevation && (
                                <ElevationChart
                                    elevationData={chartData.elevationData}
                                    totalDistance={chartData.totalDistance}
                                    elevationGain={chartData.elevationGain}
                                    elevationLoss={chartData.elevationLoss}
                                />
                    )}
                    {showSpeed && (
                        <SpeedChart
                            speedData={chartData.speedData}
                            totalDistance={chartData.totalDistance}
                            avgSpeed={avgSpeed}
                            maxSpeed={maxSpeed}
                        />
                    )}
                </View>
            )}

            {/* Map Section */}
            {rideData && rideData.length > 0 && (
                <MapBox
                    className="w-full h-64 mt-4"
                    rideData={rideData}
                />
            )}

            <Divider className="my-4" />

            <TouchableOpacity 
                className="flex flex-row items-center justify-center gap-2 p-2"
                onPress={handleLike}
                disabled={likeLoading || !user}
            >
                <Heart 
                    color={isLiked ? "#ef4444" : "white"} 
                    fill={isLiked ? "#ef4444" : "none"}
                    size={20}
                />
                <Text className="text-white">
                    {likeLoading ? "..." : likeCount}
                </Text>
            </TouchableOpacity>
        </BlurView>
    );
}