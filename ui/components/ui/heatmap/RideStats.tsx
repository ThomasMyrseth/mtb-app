import React from 'react';
import { View } from 'react-native';
import { Text } from '../text';
import { Heading } from '../heading';
import { GroupedRidesRecord } from '@/types/rideData';
import { BlurView } from 'expo-blur';

interface RideStatsProps {
  rides: GroupedRidesRecord;
  className?: string;
}

export function RideStats({ rides, className = '' }: RideStatsProps) {
  if (!rides || Object.keys(rides).length === 0) {
    return null;
  }

  const totalRides = Object.keys(rides).length;
  const totalPoints = Object.values(rides).reduce((acc, ride) => acc + ride.length, 0);
  
  // Calculate total distance (approximate using Haversine formula)
  const calculateDistance = (lat1: number, lon1: number, lat2: number, lon2: number) => {
    const R = 6371; // Earth's radius in km
    const dLat = (lat2 - lat1) * Math.PI / 180;
    const dLon = (lon2 - lon1) * Math.PI / 180;
    const a = 
      Math.sin(dLat/2) * Math.sin(dLat/2) +
      Math.cos(lat1 * Math.PI / 180) * Math.cos(lat2 * Math.PI / 180) * 
      Math.sin(dLon/2) * Math.sin(dLon/2);
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1-a));
    return R * c;
  };

  const totalDistance = Object.values(rides).reduce((totalDist, ride) => {
    const rideDistance = ride.reduce((rideDist, point, index) => {
      if (index === 0) return rideDist;
      const prevPoint = ride[index - 1];
      return rideDist + calculateDistance(
        prevPoint.latitude, prevPoint.longitude,
        point.latitude, point.longitude
      );
    }, 0);
    return totalDist + rideDistance;
  }, 0);

  // Find highest altitude across all rides
  const maxAltitude = Object.values(rides).reduce((maxAlt, ride) => {
    const rideMaxAlt = Math.max(...ride.map(point => point.altitude));
    return Math.max(maxAlt, rideMaxAlt);
  }, 0);

  return (
    <BlurView intensity={20} tint="dark" blurReductionFactor={6} className={` rounded-xl p-4 shadow-lg ${className}`}>
      <Heading size="lg" className="text-white mb-3 font-semibold">Ride Statistics</Heading>
      
      <View className="flex-row justify-between mb-2">
        <Text className="text-white">Total Rides:</Text>
        <Text className="text-white font-semibold">{totalRides}</Text>
      </View>
      
      <View className="flex-row justify-between mb-2">
        <Text className="text-white">Total Distance:</Text>
        <Text className="text-white font-semibold">{totalDistance.toFixed(1)} km</Text>
      </View>
      
      <View className="flex-row justify-between mb-2">
        <Text className="text-white">Data Points:</Text>
        <Text className="text-white font-semibold">{totalPoints.toLocaleString()}</Text>
      </View>
      
      <View className="flex-row justify-between">
        <Text className="text-white">Max Altitude:</Text>
        <Text className="text-white font-semibold">{maxAltitude.toFixed(0)} m</Text>
      </View>
    </BlurView>
  );
}