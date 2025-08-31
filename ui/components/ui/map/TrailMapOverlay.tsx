import React, { useState, useEffect } from 'react';
import { View } from 'react-native';
import MapboxGL from '@rnmapbox/maps';
import { TrailService } from '@/api/services/trailService';

interface Trail {
  id: string;
  created_at: string;
  name: string;
  description: string;
  difficulty: string;
  style: string;
  coordinates: number[][] | string; // Can be array or JSON string from database
  created_by: string;
}

interface TrailMapOverlayProps {
  visible?: boolean;
  selectedStyles?: string[];
}

// Difficulty color mapping
const DIFFICULTY_COLORS = {
  'easy': '#22c55e',     // Green
  'moderate': '#f59e0b', // Amber/Orange
  'medium': '#f59e0b', // Amber/Orange
  'hard': '#ef4444',     // Red
  'unknown': '#6b7280'   // Gray
};

// International Orange color for clear polylines
const INTERNATIONAL_ORANGE = '#FF4F00';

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

export function TrailMapOverlay({ visible = true, selectedStyles = TRAIL_STYLES }: TrailMapOverlayProps) {
  const [trails, setTrails] = useState<Trail[]>([]);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (visible) {
      loadTrails();
    }
  }, [visible]);

  const loadTrails = async () => {
    console.log("Loading trails...");
    try {
      setLoading(true);
      const response = await TrailService.getTrails({ limit: 1000 });
      
      if (response.success) {
        console.log(`found ${response.trails.length} trails`);
        console.log(`first five: ${JSON.stringify(response.trails.slice(0, 5), null, 2)}`); 
        setTrails(response.trails);
      }
    } catch (error) {
      console.error('Error loading trails:', error);
    } finally {
      setLoading(false);
    }
  };

  // Filter trails by selected styles
  const filteredTrails = trails.filter(trail => 
    selectedStyles.includes(trail.style)
  );

  const getDifficultyColor = (difficulty: string): string => {
    return DIFFICULTY_COLORS[difficulty as keyof typeof DIFFICULTY_COLORS] || DIFFICULTY_COLORS.unknown;
  };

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
            />
          </MapboxGL.ShapeSource>
        );
      })}
    </>
  );
}