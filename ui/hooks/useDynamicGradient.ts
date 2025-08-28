import { useRef, useState, useCallback } from 'react';
import { Animated, NativeSyntheticEvent, NativeScrollEvent } from 'react-native';

export interface DynamicGradientOptions {
  gradientChangeThreshold?: number;
  animationDuration?: number;
  velocityMultiplier?: number;
}

export function useDynamicGradient(options: DynamicGradientOptions = {}) {
  const {
    gradientChangeThreshold = 500,
    animationDuration = 800,
    velocityMultiplier = 1.5,
  } = options;

  const scrollY = useRef(new Animated.Value(0)).current;
  const lastScrollY = useRef(0);
  const scrollVelocity = useRef(0);
  const [currentGradientIndex, setCurrentGradientIndex] = useState(0);

  const onScroll = useCallback((event: NativeSyntheticEvent<NativeScrollEvent>) => {
    const currentY = event.nativeEvent.contentOffset.y;
    const velocity = currentY - lastScrollY.current;
    
    scrollVelocity.current = velocity * velocityMultiplier;
    lastScrollY.current = currentY;

    // Trigger gradient change based on scroll position and velocity
    const newIndex = Math.floor(
      (currentY + Math.abs(velocity) * 10) / gradientChangeThreshold
    ) % 4; // Assuming 4 gradients

    if (newIndex !== currentGradientIndex) {
      setCurrentGradientIndex(newIndex);
    }
  }, [currentGradientIndex, gradientChangeThreshold, velocityMultiplier]);

  const animatedScrollHandler = Animated.event(
    [{ nativeEvent: { contentOffset: { y: scrollY } } }],
    {
      useNativeDriver: false,
      listener: onScroll,
    }
  );

  // Generate random gradient transition for exciting effects
  const getRandomGradientTransition = useCallback(() => {
    return Math.floor(Math.random() * 4);
  }, []);

  // Smooth gradient interpolation values
  const getGradientInterpolation = useCallback((inputRange: number[], outputRange: any[]) => {
    return scrollY.interpolate({
      inputRange,
      outputRange,
      extrapolate: 'clamp',
    });
  }, [scrollY]);

  return {
    scrollY,
    currentGradientIndex,
    scrollVelocity: scrollVelocity.current,
    animatedScrollHandler,
    getRandomGradientTransition,
    getGradientInterpolation,
    onScroll,
  };
}