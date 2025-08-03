import React from 'react';
import { View, ScrollView } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { HeatMap, RideStats } from '@/components/ui/heatmap';
import { Heading } from '@/components/ui/heading';
import { useAllRidesEver } from '@/hooks/data/fetch/useAllRidesEver';
import { Spinner } from '@/components/ui/spinner';
import { Text } from '@/components/ui/text';
import { TopNavigationBar } from '@/components/ui/navigationBar/topNavigationBar';

export default function HeatmapScreen() {

    const { rides, loading, error } = useAllRidesEver();

    if (loading) {
        return <Spinner className="absolute top-1/2 left-1/2" />;
    }

    if (error) {
        return (
            <SafeAreaView className="flex-1 bg-red-500">
                <TopNavigationBar />
                <View className="p-4">
                    <Heading size="xl" className="text-white mb-4">Error</Heading>
                    <Text className="text-white">{error}</Text>
                </View>
            </SafeAreaView>
        );
    }

    return (
        <SafeAreaView className="flex-1 bg-black">
        <TopNavigationBar />
        <ScrollView className="flex-1" showsVerticalScrollIndicator={false}>
            <View className="p-4">
            <Heading size="2xl" className="text-white mb-4">
                Ride Heatmap
            </Heading>
            
            <View className="h-96 mb-4">
                <HeatMap rides={rides} />
            </View>

            <RideStats rides={rides} />
            </View>
        </ScrollView>
        </SafeAreaView>
    );
}