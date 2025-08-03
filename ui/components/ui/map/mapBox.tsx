import React, { useRef, useEffect } from 'react';
import { View } from 'react-native';
import MapboxGL from '@rnmapbox/maps';
import { RideData } from '@/types/rideData';

type MapBoxProps = {
  rideData?: RideData[];
  className?: string;
}

export function MapBox({ rideData, className = '' }: MapBoxProps) {
    MapboxGL.setAccessToken(process.env.EXPO_PUBLIC_MAPBOX_ACCESS_TOKEN || '');
    const cameraRef = useRef<MapboxGL.Camera>(null);

    console.log('rideData in MapBox:', rideData);

    if (!rideData || rideData.length === 0) {
        return null; // Return null if no ride data is available
    }

    const coordinates = rideData.map(point => [point.longitude, point.latitude]);

    //start and end used for setting a zoom level, putting markers and centering the map
    const startPoint = coordinates[0];
    const endPoint = coordinates[coordinates.length - 1];

    // Create a GeoJSON LineString feature from the coordinates
    const lineString = {
        type: 'Feature' as const,
        properties: {},
        geometry: {
        type: 'LineString' as const,
        coordinates,
        },
    };

    const bounds = coordinates.reduce(
        (acc, coord) => {
        return {
            minLng: Math.min(acc.minLng, coord[0]),
            maxLng: Math.max(acc.maxLng, coord[0]),
            minLat: Math.min(acc.minLat, coord[1]),
            maxLat: Math.max(acc.maxLat, coord[1]),
        };
        },
        {
        minLng: coordinates[0][0],
        maxLng: coordinates[0][0],
        minLat: coordinates[0][1],
        maxLat: coordinates[0][1],
        }
    );

    const centerCoordinate = [
        (bounds.minLng + bounds.maxLng) / 2,
        (bounds.minLat + bounds.maxLat) / 2,
    ];

    useEffect(() => {
        if (cameraRef.current && coordinates.length > 1) {
            // Use a small delay to ensure the map is fully initialized
            setTimeout(() => {
                cameraRef.current?.fitBounds(
                    [bounds.minLng, bounds.minLat],
                    [bounds.maxLng, bounds.maxLat],
                    [30, 30, 30, 30], // padding around the bounds
                    1000 // animation duration
                );
            }, 100);
        }
    }, [rideData, bounds.minLng, bounds.minLat, bounds.maxLng, bounds.maxLat, coordinates.length]);

    if (!rideData || rideData.length === 0) {
     return null;
    }

    return (
        <View className={`h-64 w-full rounded-lg overflow-hidden ${className}`}>
        <MapboxGL.MapView
            style={{ flex: 1 }}
            styleURL="mapbox://styles/mapbox/outdoors-v12"
            compassEnabled={true}
            logoEnabled={false}
            attributionEnabled={false}
        >
            <MapboxGL.Camera
            ref={cameraRef}
            centerCoordinate={centerCoordinate}
            />

            <MapboxGL.ShapeSource id="routeSource" shape={lineString}>
            <MapboxGL.LineLayer
                id="routeLine"
                style={{
                lineColor: '#3b82f6',
                lineWidth: 4,
                lineOpacity: 0.8,
                }}
            />
            </MapboxGL.ShapeSource>

            <MapboxGL.PointAnnotation
            id="startMarker"
            coordinate={startPoint}
            >
            <View className="w-4 h-4 bg-green-500 rounded-full border-2 border-white" />
            </MapboxGL.PointAnnotation>

            <MapboxGL.PointAnnotation
            id="endMarker"
            coordinate={endPoint}
            >
            <View className="w-4 h-4 bg-red-500 rounded-full border-2 border-white" />
            </MapboxGL.PointAnnotation>
        </MapboxGL.MapView>
        </View>
    );
}