import React, { useRef, useEffect, useState } from 'react';
import { View } from 'react-native';
import MapboxGL from '@rnmapbox/maps';
import { GroupedRidesRecord } from '@/types/rideData';
import { useCurrentLocation } from '@/hooks/useCurrentLocation';
import { Spinner } from '../spinner';
import { Text } from '../text';
import { TrailMapOverlay, TRAIL_STYLES } from '../map/TrailMapOverlay';
import { TrailInfoPopup } from '../map/TrailInfoPopup';
import { Trail } from '@/api/services/trailService';
interface HeatMapProps {
  rides: GroupedRidesRecord;
  className?: string;
  showTrails?: boolean;
  selectedTrailStyles?: string[];
  selectedDifficulties?: string[];
}

export function HeatMap({ rides, className = '', showTrails = false, selectedTrailStyles = TRAIL_STYLES, selectedDifficulties = ['easy', 'moderate', 'hard'] }: HeatMapProps) {
  MapboxGL.setAccessToken(process.env.EXPO_PUBLIC_MAPBOX_ACCESS_TOKEN || '');
  const cameraRef = useRef<MapboxGL.Camera>(null);
  const [selectedTrail, setSelectedTrail] = useState<Trail | null>(null);

  const { 
    latitude, 
    longitude, 
    loading, 
    error, 
    permissionGranted 
  } = useCurrentLocation();

  // Flatten all coordinates from all rides
  const allCoordinates = Object.values(rides)
  .flat()
  .map(point => [point.longitude, point.latitude]);

  // Move camera to user location when available
  useEffect(() => {
    if (cameraRef.current && latitude && longitude) {
      setTimeout(() => {
        cameraRef.current?.setCamera({
          centerCoordinate: [longitude || 0, latitude || 0],
          zoomLevel: 10,
          animationDuration: 1000,
        });
      }, 500);
    }
  }, [latitude, longitude]);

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

  if (!rides || Object.keys(rides).length === 0) {
    return null;
  }

    if (loading) {
    return (<Spinner className="flex-1" />);
  }

  if (error) {
    return (
      <View className="flex-1 items-center justify-center">
        <Text className="text-red-500">{error}</Text>
      </View>
    );
  }

  if (!permissionGranted) {
    return (
      <View className="flex-1 items-center justify-center">
        <Text className="text-red-500">Location permission not granted</Text>
      </View>
    );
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
          centerCoordinate={[longitude || 0, latitude || 0]}
          zoomLevel={10}
        />

        {/* Heatmap layer */}
        <MapboxGL.ShapeSource id="heatmapSource" shape={heatmapData}>
          <MapboxGL.HeatmapLayer
            id="heatmapLayer"
            style={{
              heatmapWeight: 1,
              heatmapIntensity: [
                'interpolate',
                ['linear'],
                ['zoom'],
                0, 0.1,
                5, 0.3,
                10, 0.5,
                15, 0.8,
                20, 1
              ],
              heatmapColor: [
                'interpolate',
                ['linear'],
                ['heatmap-density'],
                0, 'rgba(33,102,172,0)',
                0.2, 'rgb(103,169,207)',
                0.4, 'rgb(209,229,240)',
                0.6, 'rgb(253,219,199)',
                0.8, 'rgb(239,138,98)',
                1, 'rgb(178,24,43)'
              ],
              heatmapRadius: [
                'interpolate',
                ['linear'],
                ['zoom'],
                0, 2,
                5, 10,
                10, 20,
                15, 30,
                20, 40
              ],
              heatmapOpacity: 0.8,
            }}
          />
        </MapboxGL.ShapeSource>

        {/* Trail overlay */}
        {showTrails && (
          <TrailMapOverlay 
            visible={showTrails} 
            selectedStyles={selectedTrailStyles} 
            selectedDifficulties={selectedDifficulties}
            onTrailSelect={setSelectedTrail}
          />
        )}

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
      
      {/* Trail Info Popup - rendered outside MapView */}
      <TrailInfoPopup 
        trail={selectedTrail} 
        onClose={() => setSelectedTrail(null)} 
      />
    </View>
  );
}