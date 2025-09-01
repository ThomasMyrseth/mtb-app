import React from 'react';
import { View, TouchableOpacity } from 'react-native';
import { Trail } from '@/api/services/trailService';
import { Text } from '@/components/ui/text';
import { Heading } from '@/components/ui/heading';
import { HStack } from '@/components/ui/hstack';
import { VStack } from '@/components/ui/vstack';
import { BlurView } from 'expo-blur';

interface TrailInfoPopupProps {
  trail: Trail | null;
  onClose: () => void;
}

// Difficulty configuration to match TrailFilterPanel
const DIFFICULTY_CONFIG = {
  easy: { name: 'Easy', color: 'bg-green-500' },
  moderate: { name: 'Moderate', color: 'bg-amber-500' },
  medium: { name: 'Medium', color: 'bg-amber-500' },
  hard: { name: 'Hard', color: 'bg-red-500' },
  unknown: { name: 'Unknown', color: 'bg-gray-500' }
};

// Trail style display names to match TrailFilterPanel
const STYLE_CONFIG = {
  road: { name: 'Road', icon: '🛣️' },
  gravel: { name: 'Gravel', icon: '🪨' },
  hiking: { name: 'Hiking', icon: '🥾' },
  xc: { name: 'XC', icon: '🚵‍♂️' },
  trail: { name: 'Trail', icon: '🌲' },
  enduro: { name: 'Enduro', icon: '⛰️' },
  downhill: { name: 'Downhill', icon: '🏔️' }
};

export function TrailInfoPopup({ trail, onClose }: TrailInfoPopupProps) {
  if (!trail) return null;

  const difficultyConfig = DIFFICULTY_CONFIG[trail.difficulty as keyof typeof DIFFICULTY_CONFIG] || DIFFICULTY_CONFIG.unknown;
  const styleConfig = STYLE_CONFIG[trail.style as keyof typeof STYLE_CONFIG];

  return (
    <BlurView 
      intensity={20} 
      tint="dark" 
      blurReductionFactor={6} 
      className="absolute top-44 left-4 right-16 z-50 rounded-xl p-4 shadow-lg"
    >
      <VStack space="md">
        {/* Header with title and close button */}
        <HStack className="justify-between items-start">
          <Heading size="md" className="text-white flex-1 mr-2">
            {trail.name}
          </Heading>
          <TouchableOpacity
            onPress={onClose}
            className="bg-white/20 rounded-full p-2"
          >
            <Text className="text-white text-sm font-bold">✕</Text>
          </TouchableOpacity>
        </HStack>
        
        {/* Description */}
        {trail.description && (
          <Text className="text-white/90 text-sm">
            {trail.description}
          </Text>
        )}
        
        {/* Trail details */}
        <VStack space="sm">
          {/* Difficulty */}
          <View className="flex-row items-center justify-between p-3 rounded-lg bg-white/10">
            <HStack space="sm" className="items-center">
              <View className={`w-3 h-3 rounded-full ${difficultyConfig.color}`} />
              <Text className="text-white text-sm font-medium">
                Difficulty
              </Text>
            </HStack>
            <Text className="text-white/80 text-sm">
              {difficultyConfig.name}
            </Text>
          </View>
          
          {/* Style */}
          <View className="flex-row items-center justify-between p-3 rounded-lg bg-white/10">
            <HStack space="sm" className="items-center">
              {styleConfig && <Text size="sm">{styleConfig.icon}</Text>}
              <Text className="text-white text-sm font-medium">
                Style
              </Text>
            </HStack>
            <Text className="text-white/80 text-sm">
              {styleConfig?.name || trail.style}
            </Text>
          </View>
        </VStack>
      </VStack>
    </BlurView>
  );
}