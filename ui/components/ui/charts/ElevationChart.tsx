import React from 'react';
import { View, Dimensions } from 'react-native';
import { LineChart } from 'react-native-chart-kit';
import { Text } from '../text';
import { VStack } from '../vstack';
import { HStack } from '../hstack';

interface ElevationChartProps {
    elevationData: {
        labels: string[];
        datasets: [{
            data: number[];
            color?: () => string;
            strokeWidth?: number;
        }];
    };
    totalDistance: number;
    elevationGain: number;
    elevationLoss: number;
    className?: string;
}

export function ElevationChart({ 
    elevationData, 
    totalDistance, 
    elevationGain, 
    elevationLoss,
    className 
}: ElevationChartProps) {
    const screenWidth = Dimensions.get('window').width;
    const chartWidth = screenWidth - 82; // Account for margins

    const chartConfig = {
        backgroundColor: 'transparent',
        backgroundGradientFrom: 'rgba(0,0,0,0)',
        backgroundGradientTo: 'rgba(0,0,0,0)',
        color: (opacity = 1) => `rgba(34, 197, 94, ${opacity})`, // Green color
        strokeWidth: 2,
        barPercentage: 0.5,
        useShadowColorFromDataset: false,
        fillShadowGradient: 'rgba(34, 197, 94, 0.3)',
        fillShadowGradientOpacity: 0.3,
        decimalPlaces: 0,
        propsForLabels: {
            fontSize: 10,
            fontWeight: '400',
            fill: '#ffffff'
        },
        propsForHorizontalLabels: {
            fontSize: 10,
            fill: '#ffffff'
        },
        propsForVerticalLabels: {
            fontSize: 10,
            fill: '#ffffff'
        }
    };

    if (!elevationData.datasets[0].data.length) {
        return (
            <View className={className}>
                <Text className="text-center text-white/70">No elevation data available</Text>
            </View>
        );
    }

    return (
            <View className="flex flex-col items-center justify-center">
                <Text className="text-center text-white font-medium">Elevation</Text>
                <LineChart
                    data={elevationData}
                    width={chartWidth}
                    height={200}
                    chartConfig={chartConfig}
                    bezier={true}
                    style={{
                        marginVertical: 8,
                        borderRadius: 8,
                    }}
                    fromZero={false}
                    segments={4}
                    withHorizontalLines={true}
                    withVerticalLines={false}
                    withDots={false}
                    withShadow={true}
                />
            </View>
    );
}