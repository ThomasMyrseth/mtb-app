import React, { useState, useEffect } from 'react';
import { LinearGradient } from 'expo-linear-gradient';
import { ViewStyle } from 'react-native';
import { useColorScheme } from 'nativewind';

interface DynamicGradientProps {
  children: React.ReactNode;
  style?: ViewStyle;
  scrollY?: any; // Keep for compatibility but not used
  className?: string;
}

// Helper function to convert HSL to hex
function hslToHex(h: number, s: number, l: number): string {
  const c = (1 - Math.abs(2 * l - 1)) * s;
  const x = c * (1 - Math.abs((h / 60) % 2 - 1));
  const m = l - c / 2;
  
  let r = 0, g = 0, b = 0;
  
  if (0 <= h && h < 60) {
    r = c; g = x; b = 0;
  } else if (60 <= h && h < 120) {
    r = x; g = c; b = 0;
  } else if (120 <= h && h < 180) {
    r = 0; g = c; b = x;
  } else if (180 <= h && h < 240) {
    r = 0; g = x; b = c;
  } else if (240 <= h && h < 300) {
    r = x; g = 0; b = c;
  } else if (300 <= h && h < 360) {
    r = c; g = 0; b = x;
  }
  
  const rHex = Math.round((r + m) * 255);
  const gHex = Math.round((g + m) * 255);
  const bHex = Math.round((b + m) * 255);
  
  return "#" + ((1 << 24) + (rHex << 16) + (gHex << 8) + bHex).toString(16).slice(1);
}

// Generate time-based gradient colors
function getTimeBasedColors(isDark: boolean): string[] {
  const now = new Date();
  const hour = now.getHours();
  
  // Base hue changes every hour (0-360 degrees)
  const baseHue = (hour * 15) % 360; // 15 degrees per hour
  
  if (isDark) {
    // Dark mode: low lightness, moderate saturation
    return [
      hslToHex(baseHue, 0.3, 0.08),        // Very dark
      hslToHex((baseHue + 30) % 360, 0.35, 0.12), // Dark
      hslToHex((baseHue + 60) % 360, 0.4, 0.16),  // Medium dark
      hslToHex((baseHue + 90) % 360, 0.45, 0.20)  // Lighter dark
    ];
  } else {
    // Light mode: high lightness, low saturation
    return [
      hslToHex(baseHue, 0.15, 0.92),       // Very light
      hslToHex((baseHue + 30) % 360, 0.20, 0.88), // Light
      hslToHex((baseHue + 60) % 360, 0.25, 0.84), // Medium light
      hslToHex((baseHue + 90) % 360, 0.30, 0.80)  // Darker light
    ];
  }
}

export function DynamicGradient({ children, style, className }: DynamicGradientProps) {
  const { colorScheme } = useColorScheme();
  const [colors, setColors] = useState<string[]>([]);

  const isDark = colorScheme === 'dark';

  useEffect(() => {
    // Update colors immediately
    const updateColors = () => {
      setColors(getTimeBasedColors(isDark));
    };
    
    updateColors();
    
    // Update every hour
    const interval = setInterval(updateColors, 60 * 60 * 1000);
    
    return () => clearInterval(interval);
  }, [isDark]);

  // Fallback colors if not loaded yet
  const gradientColors = colors.length > 0 ? colors : (
    isDark 
      ? ['#1a1a1a', '#2d2d2d', '#404040', '#525252']
      : ['#f8f8f8', '#e8e8e8', '#d8d8d8', '#c8c8c8']
  );

  return (
    <LinearGradient
      colors={gradientColors}
      style={[{ flex: 1 }, style]}
      className={className}
      start={{ x: 0, y: 0 }}
      end={{ x: 1, y: 1 }}
      locations={[0, 0.3, 0.7, 1]}
    >
      {children}
    </LinearGradient>
  );
}