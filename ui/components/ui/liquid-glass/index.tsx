import React from 'react';
import { View, useColorScheme } from 'react-native';
import { BlurView } from 'expo-blur';
import type { LiquidGlassProps } from './types';
import {
  liquidGlassStyle,
  glassOverlayStyle,
  refractionBorderStyle,
  innerGlowStyle,
  contentWrapperStyle
} from './styles';

const LiquidGlass = React.forwardRef<React.ComponentRef<typeof View>, LiquidGlassProps>(
  function LiquidGlass({
    children,
    className,
    variant = 'default',
    intensity = 'medium',
    theme = 'auto',
    ...props
  }, ref) {
    
    const systemTheme = useColorScheme();
    const resolvedTheme = theme === 'auto' ? (systemTheme || 'light') : theme;
    
    const blurIntensityMap = {
      light: 30,
      medium: 50,
      strong: 80
    };
    
    const blurTintMap = {
      light: 'light' as const,
      dark: 'dark' as const
    };

    return (
      <View 
        ref={ref} 
        className={liquidGlassStyle({ 
          variant, 
          intensity, 
          theme: resolvedTheme,
          class: className 
        })}
        {...props}
      >
        {/* Base blur layer */}
        <BlurView
          intensity={blurIntensityMap[intensity]}
          tint={blurTintMap[resolvedTheme]}
          style={{ position: 'absolute', inset: 0 }}
          blurReductionFactor={4}
        />
        
        {/* Refraction border effect */}
        <View 
          className={refractionBorderStyle({ 
            theme: resolvedTheme, 
            variant 
          })} 
        />
        
        {/* Glass overlay for depth */}
        <View 
          className={glassOverlayStyle({ 
            theme: resolvedTheme 
          })} 
        />
        
        {/* Inner glow effect */}
        <View 
          className={innerGlowStyle({ 
            theme: resolvedTheme, 
            intensity 
          })} 
        />
        
        {/* Content wrapper */}
        <View 
          className={contentWrapperStyle({ 
            theme: resolvedTheme 
          })}
        >
          {children}
        </View>
      </View>
    );
  }
);

LiquidGlass.displayName = 'LiquidGlass';

export { LiquidGlass };
export type { LiquidGlassProps } from './types';