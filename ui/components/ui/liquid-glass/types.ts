import type { ReactNode } from 'react';
import type { ViewProps } from 'react-native';

export interface LiquidGlassProps extends Omit<ViewProps, 'style'> {
  children?: ReactNode;
  className?: string;
  variant?: 'default' | 'elevated' | 'subtle';
  intensity?: 'light' | 'medium' | 'strong';
  theme?: 'light' | 'dark' | 'auto';
}

export interface GlassStyleVariants {
  variant?: 'default' | 'elevated' | 'subtle';
  intensity?: 'light' | 'medium' | 'strong';
  theme?: 'light' | 'dark';
}