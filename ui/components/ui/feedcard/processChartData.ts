import { RideData } from "@/types/rideData";
import { calculateSpeed, getDistanceFromLatLonInMeters } from "./calculateSpeed";

export interface ChartDataPoint {
    distance: number;
    elevation: number;
    speed: number;
    time: number;
}

export interface ProcessedChartData {
    dataPoints: ChartDataPoint[];
    elevationData: {
        labels: string[];
        datasets: [{
            data: number[];
            color?: () => string;
            strokeWidth?: number;
        }];
    };
    speedData: {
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
}

function smoothData(data: number[], windowSize: number = 3): number[] {
    if (data.length <= windowSize) return data;
    
    const smoothed: number[] = [];
    const halfWindow = Math.floor(windowSize / 2);
    
    for (let i = 0; i < data.length; i++) {
        let sum = 0;
        let count = 0;
        
        for (let j = Math.max(0, i - halfWindow); j <= Math.min(data.length - 1, i + halfWindow); j++) {
            sum += data[j];
            count++;
        }
        
        smoothed.push(sum / count);
    }
    
    return smoothed;
}



export function processChartData(rideData: RideData[], smoothElevation: boolean = true): ProcessedChartData {
    if (rideData.length < 2) {
        return {
            dataPoints: [],
            elevationData: { labels: [], datasets: [{ data: [] }] },
            speedData: { labels: [], datasets: [{ data: [] }] },
            totalDistance: 0,
            elevationGain: 0,
            elevationLoss: 0
        };
    }

    // Sort by timestamp to ensure chronological order
    const sortedData = [...rideData].sort((a, b) => 
        new Date(a.timestamp).getTime() - new Date(b.timestamp).getTime()
    );

    // Calculate cumulative distance and process data points
    const dataPoints: ChartDataPoint[] = [];
    let cumulativeDistance = 0;
    let elevationGain = 0;
    let elevationLoss = 0;
    let prevElevation = sortedData[0].altitude;

    for (let i = 0; i < sortedData.length; i++) {
        const point = sortedData[i];
        
        if (i > 0) {
            const prevPoint = sortedData[i - 1];
            const segmentDistance = getDistanceFromLatLonInMeters(
                prevPoint.latitude,
                prevPoint.longitude,
                point.latitude,
                point.longitude
            );
            cumulativeDistance += segmentDistance;

            // Calculate elevation gain/loss
            const elevationDiff = point.altitude - prevElevation;
            if (elevationDiff > 0) {
                elevationGain += elevationDiff;
            } else {
                elevationLoss += Math.abs(elevationDiff);
            }
            prevElevation = point.altitude;
        }

        const [speeds, avgSpeed, maxSpeed] = calculateSpeed(sortedData);
        const time = new Date(point.timestamp).getTime();

        dataPoints.push({
            distance: cumulativeDistance,
            elevation: point.altitude,
            speed: speeds[i - 1] || 0,
            time
        });
    }

    // Extract elevation and speed arrays
    const elevations = dataPoints.map(p => p.elevation);
    const speeds = dataPoints.map(p => p.speed);

    // Apply smoothing if requested
    const processedElevations = smoothElevation ? smoothData(elevations, 5) : elevations;
    const processedSpeeds = smoothData(speeds, 3);

    // Create distance labels (every ~10% of the route)
    const labelCount = Math.min(10, dataPoints.length);
    const labelIndices = Array.from({ length: labelCount }, (_, i) => 
        Math.floor((i * (dataPoints.length - 1)) / (labelCount - 1))
    );

    const labels = labelIndices.map(i => {
        const distanceKm = dataPoints[i].distance / 1000;
        return distanceKm < 1 ? `${Math.round(dataPoints[i].distance)}m` : `${distanceKm.toFixed(1)}km`;
    });

    // Sample data for chart (to avoid too many points)
    const sampleIndices = labelIndices;
    const sampledElevations = sampleIndices.map(i => processedElevations[i]);
    const sampledSpeeds = sampleIndices.map(i => processedSpeeds[i]);

    return {
        dataPoints,
        elevationData: {
            labels,
            datasets: [{
                data: sampledElevations,
                color: () => `rgba(34, 197, 94, 0.8)`, // Green
                strokeWidth: 2
            }]
        },
        speedData: {
            labels,
            datasets: [{
                data: sampledSpeeds,
                color: () => `rgba(59, 130, 246, 0.8)`, // Blue
                strokeWidth: 2
            }]
        },
        totalDistance: cumulativeDistance,
        elevationGain,
        elevationLoss
    };
}