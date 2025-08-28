import { useColorScheme } from 'nativewind';
import { useCallback, useEffect, useState } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';

export type ThemeMode = 'light' | 'dark' | 'system';

export function useTheme() {
  const { colorScheme, setColorScheme } = useColorScheme();
  const [themeMode, setThemeMode] = useState<ThemeMode>('system');

  // Load theme preference from storage on mount
  useEffect(() => {
    const loadThemePreference = async () => {
      try {
        const savedTheme = await AsyncStorage.getItem('themeMode');
        if (savedTheme && ['light', 'dark', 'system'].includes(savedTheme)) {
          setThemeMode(savedTheme as ThemeMode);
          setColorScheme(savedTheme as 'light' | 'dark' | 'system');
        }
      } catch (error) {
        console.warn('Failed to load theme preference:', error);
      }
    };

    loadThemePreference();
  }, [setColorScheme]);

  // Toggle between light/dark modes
  const toggleTheme = useCallback(async () => {
    const newMode: ThemeMode = colorScheme === 'dark' ? 'light' : 'dark';
    setThemeMode(newMode);
    setColorScheme(newMode);
    
    try {
      await AsyncStorage.setItem('themeMode', newMode);
    } catch (error) {
      console.warn('Failed to save theme preference:', error);
    }
  }, [colorScheme, setColorScheme]);

  // Set specific theme mode
  const setTheme = useCallback(async (mode: ThemeMode) => {
    setThemeMode(mode);
    setColorScheme(mode);
    
    try {
      await AsyncStorage.setItem('themeMode', mode);
    } catch (error) {
      console.warn('Failed to save theme preference:', error);
    }
  }, [setColorScheme]);

  const isDark = colorScheme === 'dark';
  const isLight = colorScheme === 'light';

  return {
    colorScheme,
    themeMode,
    isDark,
    isLight,
    toggleTheme,
    setTheme,
  };
}