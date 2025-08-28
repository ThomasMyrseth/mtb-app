import React from 'react';
import { TouchableOpacity, View } from 'react-native';
import { Moon, Sun, Monitor } from 'lucide-react-native';
import { useTheme } from '@/hooks/useTheme';
import { Text } from '../text';

export function ThemeToggle() {
  const { isDark, themeMode, toggleTheme, setTheme } = useTheme();

  const getIcon = () => {
    if (themeMode === 'system') {
      return <Monitor size={20} color={isDark ? '#fff' : '#000'} />;
    }
    return isDark ? 
      <Moon size={20} color="#fff" /> : 
      <Sun size={20} color="#000" />;
  };

  const cycleTheme = () => {
    switch (themeMode) {
      case 'light':
        setTheme('dark');
        break;
      case 'dark':
        setTheme('system');
        break;
      case 'system':
        setTheme('light');
        break;
    }
  };

  return (
    <TouchableOpacity
      onPress={cycleTheme}
      className={`p-2 rounded-full ${
        isDark ? 'bg-white/10' : 'bg-black/10'
      }`}
      accessibilityLabel={`Switch to ${
        themeMode === 'light' ? 'dark' : themeMode === 'dark' ? 'system' : 'light'
      } mode`}
    >
      <View className="flex-row items-center gap-2">
        {getIcon()}
        <Text className={`text-sm ${isDark ? 'text-white' : 'text-black'}`}>
          {themeMode}
        </Text>
      </View>
    </TouchableOpacity>
  );
}