import React, { useState } from 'react';
import { View } from 'react-native';
import MapboxGL from '@rnmapbox/maps';
import { useTrailsContext } from '@/app/context/trailsContext';
import { Trail } from '@/api/services/trailService';
import { TrailInfoPopup } from './TrailInfoPopup';


interface TrailMapOverlayProps {
  visible?: boolean;
  selectedStyles?: string[];
  selectedDifficulties?: string[];
}

// Difficulty color mapping
const DIFFICULTY_COLORS = {
  'easy': '#22c55e',     // Green
  'moderate': '#f59e0b', // Amber/Orange
  'medium': '#f59e0b', // Amber/Orange
  'hard': '#ef4444',     // Red
  'unknown': '#6b7280'   // Gray
};

// Style options for toggle controls
export const TRAIL_STYLES = [
  'road',
  'gravel', 
  'hiking',
  'xc',
  'trail',
  'enduro',
  'downhill'
];

export function TrailMapOverlay({ visible = true, selectedStyles = TRAIL_STYLES, selectedDifficulties = ['easy', 'moderate', 'hard'] }: TrailMapOverlayProps) {
  const { trails, loading } = useTrailsContext();
  const [selectedTrail, setSelectedTrail] = useState<Trail | null>(null);

  // Filter trails by selected styles and difficulties
  const filteredTrails = trails.filter(trail => 
    selectedStyles.includes(trail.style) && 
    (selectedDifficulties.includes(trail.difficulty) || selectedDifficulties.includes('medium') && trail.difficulty === 'moderate')
  );

  const getDifficultyColor = (difficulty: string): string => {
    return DIFFICULTY_COLORS[difficulty as keyof typeof DIFFICULTY_COLORS] || DIFFICULTY_COLORS.unknown;
  };

  console.log(`displaying ${filteredTrails.length} trails`);
  console.log(`visible is ${visible}, loading is ${loading}`)
  
  if (!visible || loading) {
    return null;
  }


  return (
    <>
      {filteredTrails.map((trail, index) => {
        // Parse coordinates from JSON string
        let coordinates;
        try {
          coordinates = typeof trail.coordinates === 'string' 
            ? JSON.parse(trail.coordinates) 
            : trail.coordinates;
        } catch {
          return null;
        }

        if (!Array.isArray(coordinates) || coordinates.length < 2) {
          return null;
        }

        // Create GeoJSON LineString for the trail
        const lineString = {
          type: 'Feature' as const,
          properties: {
            difficulty: trail.difficulty,
            style: trail.style,
            name: trail.name
          },
          geometry: {
            type: 'LineString' as const,
            coordinates: coordinates,
          },
        };

        const difficultyColor = getDifficultyColor(trail.difficulty);

        return (
          <MapboxGL.ShapeSource 
            key={`trail-${trail.id || index}`} 
            id={`trailSource-${trail.id || index}`} 
            shape={lineString}
          >
            <MapboxGL.LineLayer
              id={`trailLine-${trail.id || index}`}
              style={{
                lineColor: difficultyColor,
                lineWidth: [
                  'interpolate',
                  ['linear'],
                  ['zoom'],
                  8, 2,
                  12, 3,
                  16, 4,
                  20, 6
                ],
                lineOpacity: 0.8,
                lineCap: 'round',
                lineJoin: 'round'
              }}
              onPress={() => setSelectedTrail(trail)}
            />
          </MapboxGL.ShapeSource>
        );
      })}
      
      <TrailInfoPopup 
        trail={selectedTrail} 
        onClose={() => setSelectedTrail(null)} 
      />
    </>
  );
}