import React from 'react';
import { View, TouchableOpacity } from 'react-native';
import { LiquidGlass } from '../liquid-glass';
import { HStack } from '../hstack';
import { VStack } from '../vstack';
import { Text } from '../text';
import { Heading } from '../heading';
import { TRAIL_STYLES } from './TrailMapOverlay';

interface TrailFilterPanelProps {
  selectedStyles: string[];
  selectedDifficulties: string[];
  onStyleToggle: (style: string) => void;
  onDifficultyToggle: (difficulty: string) => void;
  className?: string;
}

// Trail style display names and icons
const STYLE_CONFIG = {
  road: { name: 'Road', icon: '🛣️' },
  gravel: { name: 'Gravel', icon: '🪨' },
  hiking: { name: 'Hiking', icon: '🥾' },
  xc: { name: 'XC', icon: '🚵‍♂️' },
  trail: { name: 'Trail', icon: '🌲' },
  enduro: { name: 'Enduro', icon: '⛰️' },
  downhill: { name: 'Downhill', icon: '🏔️' }
};

// Difficulty configuration
const DIFFICULTY_CONFIG = {
  easy: { name: 'Easy', icon: '🟢', color: 'bg-green-500' },
  moderate: { name: 'Moderate', icon: '🟡', color: 'bg-amber-500' },
  medium: { name: 'Medium', icon: '🟡', color: 'bg-amber-500' },
  hard: { name: 'Hard', icon: '🔴', color: 'bg-red-500' }
};

const DIFFICULTY_LEVELS = ['easy', 'moderate', 'hard'];

export function TrailFilterPanel({ 
  selectedStyles, 
  selectedDifficulties, 
  onStyleToggle, 
  onDifficultyToggle, 
  className = '' 
}: TrailFilterPanelProps) {
  
  const toggleAllStyles = () => {
    const shouldSelectAll = selectedStyles.length !== TRAIL_STYLES.length;
    TRAIL_STYLES.forEach(style => {
      if (shouldSelectAll && !selectedStyles.includes(style)) {
        onStyleToggle(style);
      } else if (!shouldSelectAll && selectedStyles.includes(style)) {
        onStyleToggle(style);
      }
    });
  };

  const toggleAllDifficulties = () => {
    const shouldSelectAll = selectedDifficulties.length !== DIFFICULTY_LEVELS.length;
    DIFFICULTY_LEVELS.forEach(difficulty => {
      if (shouldSelectAll && !selectedDifficulties.includes(difficulty)) {
        onDifficultyToggle(difficulty);
      } else if (!shouldSelectAll && selectedDifficulties.includes(difficulty)) {
        onDifficultyToggle(difficulty);
      }
    });
  };

  return (
    <LiquidGlass
      variant="elevated"
      intensity="medium" 
      intensity={20} 
      tint="dark" 
      blurReductionFactor={6} 
      className={`rounded-xl p-4 shadow-lg ${className}`}
    >
      <VStack space="lg">
        {/* Trail Types Section */}
        <VStack space="md">
          <HStack className="justify-between items-center">
            <Heading size="sm" className="text-white">Trail Types</Heading>
            <TouchableOpacity onPress={toggleAllStyles}>
              <Text size="xs" className="text-white/80 font-semibold">
                {selectedStyles.length === TRAIL_STYLES.length ? 'None' : 'All'}
              </Text>
            </TouchableOpacity>
          </HStack>
          
          <VStack space="xs">
            {TRAIL_STYLES.map((style) => {
              const config = STYLE_CONFIG[style as keyof typeof STYLE_CONFIG];
              const isSelected = selectedStyles.includes(style);
              
              return (
                <TouchableOpacity
                  key={style}
                  onPress={() => onStyleToggle(style)}
                  className={`flex-row items-center justify-between p-3 rounded-lg ${
                    isSelected 
                      ? 'bg-white/20' 
                      : 'bg-white/10'
                  }`}
                >
                  <HStack space="sm" className="items-center">
                    <Text size="md">{config.icon}</Text>
                    <Text 
                      size="sm" 
                      className={`font-medium ${
                        isSelected ? 'text-white' : 'text-white/70'
                      }`}
                    >
                      {config.name}
                    </Text>
                  </HStack>
                  <View 
                    className={`w-5 h-5 rounded border-2 ${
                      isSelected 
                        ? 'bg-white border-white' 
                        : 'border-white/50'
                    }`}
                  >
                    {isSelected && (
                      <Text className="text-black text-xs text-center leading-4">✓</Text>
                    )}
                  </View>
                </TouchableOpacity>
              );
            })}
          </VStack>
        </VStack>

        {/* Difficulty Section */}
        <VStack space="md">
          <HStack className="justify-between items-center">
            <Heading size="sm" className="text-white">Difficulty</Heading>
            <TouchableOpacity onPress={toggleAllDifficulties}>
              <Text size="xs" className="text-white/80 font-semibold">
                {selectedDifficulties.length === DIFFICULTY_LEVELS.length ? 'None' : 'All'}
              </Text>
            </TouchableOpacity>
          </HStack>
          
          <VStack space="xs">
            {DIFFICULTY_LEVELS.map((difficulty) => {
              const config = DIFFICULTY_CONFIG[difficulty as keyof typeof DIFFICULTY_CONFIG];
              const isSelected = selectedDifficulties.includes(difficulty);
              
              return (
                <TouchableOpacity
                  key={difficulty}
                  onPress={() => onDifficultyToggle(difficulty)}
                  className={`flex-row items-center justify-between p-3 rounded-lg ${
                    isSelected 
                      ? 'bg-white/20' 
                      : 'bg-white/10'
                  }`}
                >
                  <HStack space="sm" className="items-center">
                    <View className={`w-3 h-3 rounded-full ${config.color}`} />
                    <Text 
                      size="sm" 
                      className={`font-medium ${
                        isSelected ? 'text-white' : 'text-white/70'
                      }`}
                    >
                      {config.name}
                    </Text>
                  </HStack>
                  <View 
                    className={`w-5 h-5 rounded border-2 ${
                      isSelected 
                        ? 'bg-white border-white' 
                        : 'border-white/50'
                    }`}
                  >
                    {isSelected && (
                      <Text className="text-black text-xs text-center leading-4">✓</Text>
                    )}
                  </View>
                </TouchableOpacity>
              );
            })}
          </VStack>
        </VStack>
      </VStack>
    </LiquidGlass>
  );
}