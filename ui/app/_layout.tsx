import React, { useEffect, useRef } from 'react';
import { View } from 'react-native';
import "@/global.css";
import { GluestackUIProvider } from "@/components/ui/gluestack-ui-provider";
import { BottomNavigationBar, BottomNavigationBarRef } from '@/components/ui/navigationBar/bottomNavigationBar';
import { StatusBar } from 'expo-status-bar';
import { GestureHandlerRootView } from 'react-native-gesture-handler';

import DatabaseService from '@/api/services/databaseService';
import '../api/tasks/locationTask'
import { LocationService } from '@/api/services/locationService';
import { RideService } from '@/api/services/rideService';

// Import context providers
import { UserProvider } from '@/app/context/userContext';
import { FeedProvider } from '@/app/context/feedContext';
import { FriendsFeedProvider } from '@/app/context/friendsFeedContext';
import { RidesProvider } from '@/app/context/ridesContext';
import { AllRidesEverProvider } from '@/app/context/allRidesEverContext';
import { TrailsProvider } from '@/app/context/trailsContext';
import { FollowersProvider } from '@/app/context/followersContext';
import { PageBufferProvider, PageBuffer } from '@/components/PageBuffer';


LocationService.initialize();

export default function Layout() {
  const navRef = useRef<BottomNavigationBarRef>(null);

  const handleUserInteraction = () => {
    navRef.current?.triggerHideShow();
  };

  //initialize local
  useEffect(() => {
    const initializeDatabase = async () => {
      try {
        await DatabaseService.getInstance().initialize();
        // Restore current ride state from storage after database is ready
        await RideService.getInstance().restoreCurrentRideFromStorage();
      } catch (error) {
        console.error('Failed to initialize database:', error);
      }
    };
    initializeDatabase();
  }, []);

  useEffect(() => {
    const serverUrl = process.env.EXPO_PUBLIC_SERVER_URL;
    console.log('Server URL:', serverUrl);
  }, []);

  return (
    <GestureHandlerRootView style={{ flex: 1 }}>
      <UserProvider>
        <FeedProvider>
          <FriendsFeedProvider>
            <RidesProvider>
              <AllRidesEverProvider>
                <TrailsProvider>
                    <FollowersProvider>
                    <PageBufferProvider initialPage="feed">
                      <GluestackUIProvider mode="system">
                        <StatusBar hidden={true} />
                        <View 
                          style={{ flex: 1 }}
                          onTouchStart={handleUserInteraction}
                        >
                          <PageBuffer />
                          <BottomNavigationBar ref={navRef} />
                        </View>
                      </GluestackUIProvider>
                    </PageBufferProvider>
                  </FollowersProvider>
                </TrailsProvider>
              </AllRidesEverProvider>
            </RidesProvider>
          </FriendsFeedProvider>
        </FeedProvider>
      </UserProvider>
    </GestureHandlerRootView>
  );
}