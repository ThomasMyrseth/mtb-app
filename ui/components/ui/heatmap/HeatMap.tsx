import React, { useRef, useEffect } from 'react';
import { View } from 'react-native';
import MapboxGL from '@rnmapbox/maps';
import { GroupedRidesRecord } from '@/types/rideData';

interface HeatMapProps {
  rides: GroupedRidesRecord;
  className?: string;
}

export function HeatMap({ rides, className = '' }: HeatMapProps) {
  MapboxGL.setAccessToken(process.env.EXPO_PUBLIC_MAPBOX_ACCESS_TOKEN || '');
  const cameraRef = useRef<MapboxGL.Camera>(null);

  // Flatten all coordinates from all rides
  const allCoordinates = Object.values(rides)
  .flat()
  .map(point => [point.longitude, point.latitude]);

  // Calculate bounds for all rides
  const bounds = allCoordinates.reduce(
    (acc, coord) => ({
      minLng: Math.min(acc.minLng, coord[0]),
      maxLng: Math.max(acc.maxLng, coord[0]),
      minLat: Math.min(acc.minLat, coord[1]),
      maxLat: Math.max(acc.maxLat, coord[1]),
    }),
    {
      minLng: allCoordinates[0][0],
      maxLng: allCoordinates[0][0],
      minLat: allCoordinates[0][1],
      maxLat: allCoordinates[0][1],
    }
  );

  const centerCoordinate = [
    (bounds.minLng + bounds.maxLng) / 2,
    (bounds.minLat + bounds.maxLat) / 2,
  ];

  // Create heatmap data points
  const heatmapData = {
    type: 'FeatureCollection' as const,
    features: allCoordinates.map(coord => ({
      type: 'Feature' as const,
      properties: {
        weight: 1,
      },
      geometry: {
        type: 'Point' as const,
        coordinates: coord,
      },
    })),
  };

  useEffect(() => {
    if (cameraRef.current && allCoordinates.length > 1) {
      setTimeout(() => {
        cameraRef.current?.fitBounds(
          [bounds.minLng, bounds.minLat],
          [bounds.maxLng, bounds.maxLat],
          [50, 50, 50, 50],
          1000
        );
      }, 100);
    }
  }, [rides, bounds.minLng, bounds.minLat, bounds.maxLng, bounds.maxLat, allCoordinates.length]);

  if (!rides || Object.keys(rides).length === 0) {
    return null;
  }

  return (
    <View className={`w-full h-full rounded-lg overflow-hidden ${className}`}>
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

        {/* Heatmap layer */}
        <MapboxGL.ShapeSource id="heatmapSource" shape={heatmapData}>
          <MapboxGL.HeatmapLayer
            id="heatmapLayer"
            style={{
              heatmapWeight: 1,
              heatmapIntensity: {
                stops: [
                  [0, 0.1],
                  [5, 0.3],
                  [10, 0.5],
                  [15, 0.8],
                  [20, 1],
                ],
              },
              heatmapColor: [
                'interpolate',
                ['linear'],
                ['heatmap-density'],
                0, 'rgba(33,102,172,0)',
                0.2, 'rgb(103,169,207)',
                0.4, 'rgb(209,229,240)',
                0.6, 'rgb(253,219,199)',
                0.8, 'rgb(239,138,98)',
                1, 'rgb(178,24,43)',
              ],
              heatmapRadius: {
                stops: [
                  [0, 2],
                  [5, 10],
                  [10, 20],
                  [15, 30],
                  [20, 40],
                ],
              },
              heatmapOpacity: 0.8,
            }}
          />
        </MapboxGL.ShapeSource>

        {/* Individual ride paths as subtle lines */}
        {Object.entries(rides).map(([rideId, ride], index) => {
          const rideCoordinates = ride.map(point => [point.longitude, point.latitude]);
          const lineString = {
            type: 'Feature' as const,
            properties: {},
            geometry: {
              type: 'LineString' as const,
              coordinates: rideCoordinates,
            },
          };

          return (
            <MapboxGL.ShapeSource key={`ride-${index}`} id={`rideSource-${index}`} shape={lineString}>
              <MapboxGL.LineLayer
                id={`rideLine-${index}`}
                style={{
                  lineColor: '#ffffff',
                  lineWidth: 1,
                  lineOpacity: 0.3,
                }}
              />
            </MapboxGL.ShapeSource>
          );
        })}
      </MapboxGL.MapView>
    </View>
  );
}