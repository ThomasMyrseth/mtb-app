import { useBottomTabBarHeight } from '@react-navigation/bottom-tabs';
import { LiquidGlass } from './liquid-glass';
import { StyleSheet } from 'react-native';

export default function BlurTabBarBackground() {
  return (
    <LiquidGlass
      variant="subtle"
      intensity="light"
      style={StyleSheet.absoluteFill}
    />
  );
}

export function useBottomTabOverflow() {
  return useBottomTabBarHeight();
}
