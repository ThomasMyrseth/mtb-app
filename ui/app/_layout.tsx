import React, { useRef } from 'react';
import { Slot } from 'expo-router';
import { View } from 'react-native';
import "@/global.css";
import { GluestackUIProvider } from "@/components/ui/gluestack-ui-provider";
import { BottomNavigationBar, BottomNavigationBarRef } from '@/components/ui/navigationBar/bottomNavigationBar';
import { StatusBar } from 'expo-status-bar';
import { GestureHandlerRootView } from 'react-native-gesture-handler';

import '../api/tasks/locationTask'
import { LocationService } from '@/api/services/locationService';


LocationService.initialize();

export default function Layout() {
  const navRef = useRef<BottomNavigationBarRef>(null);

  const handleUserInteraction = () => {
    navRef.current?.triggerHideShow();
  };

  return (
    <GestureHandlerRootView style={{ flex: 1 }}>
      <GluestackUIProvider mode="light">
        <StatusBar hidden={true} />
        <View 
          style={{ flex: 1 }}
          onTouchStart={handleUserInteraction}
        >
          <Slot />
          <BottomNavigationBar ref={navRef} />
        </View>
      </GluestackUIProvider>
    </GestureHandlerRootView>
  );
}