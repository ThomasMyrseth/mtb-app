//app/_layout.tsx

import { Slot } from 'expo-router';
import "@/global.css";
import { GluestackUIProvider } from "@/components/ui/gluestack-ui-provider";
import { BottomNavigationBar } from '@/components/ui/navigationBar/bottomNavigationBar';
import { StatusBar } from 'expo-status-bar';
import { GestureHandlerRootView } from 'react-native-gesture-handler';

export default function Layout() {
  return (
    <GestureHandlerRootView style={{ flex: 1 }}>
      <GluestackUIProvider mode="light">
        <StatusBar hidden={true} />
        <Slot />
        <BottomNavigationBar />
      </GluestackUIProvider>
    </GestureHandlerRootView>
  );
}