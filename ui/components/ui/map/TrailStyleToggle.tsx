import React from 'react';
import { View, TouchableOpacity } from 'react-native';
import { HStack } from '../hstack';
import { VStack } from '../vstack';
import { Text } from '../text';
import { Heading } from '../heading';
import { TRAIL_STYLES } from './TrailMapOverlay';

interface TrailStyleToggleProps {
  selectedStyles: string[];
  onStyleToggle: (style: string) => void;
  className?: string;
}

// Style display names and icons
const STYLE_CONFIG = {
  road: { name: 'Road', icon: '🛣️' },
  gravel: { name: 'Gravel', icon: '🪨' },
  hiking: { name: 'Hiking', icon: '🥾' },
  xc: { name: 'XC', icon: '🚵‍♂️' },
  trail: { name: 'Trail', icon: '🌲' },
  enduro: { name: 'Enduro', icon: '⛰️' },
  downhill: { name: 'Downhill', icon: '🏔️' }
};

export function TrailStyleToggle({ selectedStyles, onStyleToggle, className = '' }: TrailStyleToggleProps) {
  const toggleStyle = (style: string) => {
    onStyleToggle(style);
  };

  const toggleAll = () => {
    // If all are selected, deselect all. Otherwise, select all.
    const shouldSelectAll = selectedStyles.length !== TRAIL_STYLES.length;
    TRAIL_STYLES.forEach(style => {
      if (shouldSelectAll && !selectedStyles.includes(style)) {
        onStyleToggle(style);
      } else if (!shouldSelectAll && selectedStyles.includes(style)) {
        onStyleToggle(style);
      }
    });
  };

  return (
    <View className={`bg-background-0/90 backdrop-blur-sm rounded-xl p-4 ${className}`}>
      <VStack space="md">
        <HStack className="justify-between items-center">
          <Heading size="sm">Trail Styles</Heading>
          <TouchableOpacity onPress={toggleAll}>
            <Text size="xs" className="text-primary-500 font-semibold">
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
                onPress={() => toggleStyle(style)}
                className={`flex-row items-center justify-between p-3 rounded-lg border ${
                  isSelected 
                    ? 'bg-primary-50 border-primary-200' 
                    : 'bg-background-50 border-outline-300'
                }`}
              >
                <HStack space="sm" className="items-center">
                  <Text size="md">{config.icon}</Text>
                  <Text 
                    size="sm" 
                    className={`font-medium ${
                      isSelected ? 'text-primary-700' : 'text-typography-700'
                    }`}
                  >
                    {config.name}
                  </Text>
                </HStack>
                <View 
                  className={`w-5 h-5 rounded border-2 ${
                    isSelected 
                      ? 'bg-primary-500 border-primary-500' 
                      : 'border-outline-400'
                  }`}
                >
                  {isSelected && (
                    <Text className="text-white text-xs text-center leading-4">✓</Text>
                  )}
                </View>
              </TouchableOpacity>
            );
          })}
        </VStack>
        
        {/* Legend */}
        <VStack space="xs">
          <Heading size="xs">Difficulty Colors</Heading>
          <HStack space="md" className="flex-wrap">
            <HStack space="xs" className="items-center">
              <View className="w-3 h-3 rounded-full bg-green-500" />
              <Text size="xs">Easy</Text>
            </HStack>
            <HStack space="xs" className="items-center">
              <View className="w-3 h-3 rounded-full bg-amber-500" />
              <Text size="xs">Moderate</Text>
            </HStack>
            <HStack space="xs" className="items-center">
              <View className="w-3 h-3 rounded-full bg-red-500" />
              <Text size="xs">Hard</Text>
            </HStack>
          </HStack>
        </VStack>
      </VStack>
    </View>
  );
}