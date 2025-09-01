import React from 'react';
import { View, TouchableOpacity } from 'react-native';
import { Trail } from '@/api/services/trailService';
import { Text } from '@/components/ui/text';
import { Heading } from '@/components/ui/heading';

interface TrailInfoPopupProps {
  trail: Trail | null;
  onClose: () => void;
}

// Difficulty color mapping
const DIFFICULTY_COLORS = {
  'easy': '#22c55e',     // Green
  'moderate': '#f59e0b', // Amber/Orange
  'medium': '#f59e0b', // Amber/Orange
  'hard': '#ef4444',     // Red
  'unknown': '#6b7280'   // Gray
};

const getDifficultyColor = (difficulty: string): string => {
  return DIFFICULTY_COLORS[difficulty as keyof typeof DIFFICULTY_COLORS] || DIFFICULTY_COLORS.unknown;
};

export function TrailInfoPopup({ trail, onClose }: TrailInfoPopupProps) {
  if (!trail) return null;

  return (
    <View className="absolute top-4 left-4 right-4 z-50">
      <View className="bg-black/80 rounded-lg p-4 backdrop-blur-sm">
        <View className="flex-row justify-between items-start mb-2">
          <Heading size="md" className="text-white flex-1 mr-2">
            {trail.name}
          </Heading>
          <TouchableOpacity
            onPress={onClose}
            className="bg-white/20 rounded-full p-1"
          >
            <Text className="text-white text-lg font-bold px-2">×</Text>
          </TouchableOpacity>
        </View>
        
        {trail.description && (
          <Text className="text-white/90 text-sm mb-2">
            {trail.description}
          </Text>
        )}
        
        <View className="flex-row space-x-4">
          <View className="flex-row items-center">
            <Text className="text-white/70 text-xs uppercase font-semibold">
              Difficulty: 
            </Text>
            <View 
              className="ml-2 px-2 py-1 rounded-full"
              style={{ backgroundColor: getDifficultyColor(trail.difficulty) }}
            >
              <Text className="text-white text-xs font-bold">
                {trail.difficulty}
              </Text>
            </View>
          </View>
          
          <View className="flex-row items-center">
            <Text className="text-white/70 text-xs uppercase font-semibold">
              Style: 
            </Text>
            <Text className="text-white text-xs ml-2 bg-white/20 px-2 py-1 rounded-full">
              {trail.style}
            </Text>
          </View>
        </View>
      </View>
    </View>
  );
}