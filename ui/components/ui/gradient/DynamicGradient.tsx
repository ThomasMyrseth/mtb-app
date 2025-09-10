import { useColorScheme } from "react-native";
import LinearGradient from "react-native-linear-gradient";
import { useEffect, useRef } from "react";
import { Animated } from "react-native";

interface DynamicGradientProps {
  children: React.ReactNode;
  className?: string;
  scrollY?: Animated.Value;
}

export function DynamicGradient({ children, className, scrollY }: DynamicGradientProps) {
  const colorScheme = useColorScheme();
  const animatedValue = useRef(new Animated.Value(0)).current;

  // Enhanced gradient colors for better glass effect visibility
  const lightModeColors = [
    "#f1f5f9", // slate-100
    "#e2e8f0", // slate-200 (brighter)
    "#94a3b8", // slate-400 (brighter)
    "#334155", // slate-700
    "#0f172a"  // slate-900
  ];

  const darkModeColors = [
    "#0f0c29", // deep purple
    "#24243e", // dark slate
    "#302b63", // purple blue
    "#0f0c29", // deep purple
    "#000000"  // black
  ];

  const colors = colorScheme === "dark" ? darkModeColors : lightModeColors;

  // Subtle gradient animation
  useEffect(() => {
    const animate = () => {
      Animated.loop(
        Animated.sequence([
          Animated.timing(animatedValue, {
            toValue: 1,
            duration: 8000,
            useNativeDriver: false,
          }),
          Animated.timing(animatedValue, {
            toValue: 0,
            duration: 8000,
            useNativeDriver: false,
          }),
        ])
      ).start();
    };
    
    animate();
  }, [animatedValue]);

  return (
    <LinearGradient
      colors={colors}
      start={{ x: 0, y: 0 }}
      end={{ x: 1, y: 1 }}
      style={{ flex: 1 }} // Slightly reduced opacity for better glass effect
    >
      {children}
    </LinearGradient>
  );
}