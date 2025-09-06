import React, { useState, createContext, useContext, ReactNode } from 'react';
import { View } from 'react-native';

// Import your page components
import FeedPage from '@/app/feed/index';
import FriendsPage from '@/app/friends';
import ProfilePage from '@/app/profile/index';
import RecordPage from '@/app/record/index';
import AuthIndexPage from '@/app/auth/login';
import HeatmapScreen from '@/app/heatmap';
import { UserProfile } from '@/components/ui/userProfile';

type PageName = 'feed' | 'friends' | 'profile' | 'record' | 'auth/login' | 'heatmap' | 'userProfile';

interface PageParams {
  userId?: string;
}

interface PageBufferContextType {
  currentPage: PageName;
  pageParams?: PageParams;
  setCurrentPage: (page: PageName, params?: PageParams) => void;
}

const PageBufferContext = createContext<PageBufferContextType | undefined>(undefined);

export function usePageBuffer() {
  const context = useContext(PageBufferContext);
  if (!context) {
    throw new Error('usePageBuffer must be used within PageBufferProvider');
  }
  return context;
}

// Create a separate hook for easier access
export function usePageBufferContext() {
  return usePageBuffer();
}

interface PageBufferProviderProps {
  children: ReactNode;
  initialPage?: PageName;
}

export function PageBufferProvider({ children, initialPage = 'feed' }: PageBufferProviderProps) {
  const [currentPage, setCurrentPage] = useState<PageName>(initialPage);
  const [pageParams, setPageParams] = useState<PageParams | undefined>();

  const handleSetCurrentPage = (page: PageName, params?: PageParams) => {
    setCurrentPage(page);
    setPageParams(params);
  };

  return (
    <PageBufferContext.Provider value={{ currentPage, pageParams, setCurrentPage: handleSetCurrentPage }}>
      {children}
    </PageBufferContext.Provider>
  );
}

export function PageBuffer() {
  const { currentPage, pageParams } = usePageBuffer();

  return (
    <View style={{ flex: 1 }}>
      {/* Feed Page - Always rendered but hidden/shown based on currentPage */}
      <View 
        style={{ 
          flex: 1,
          display: currentPage === 'feed' ? 'flex' : 'none'
        }}
      >
        <FeedPage />
      </View>

      {/* Friends Page - Always rendered but hidden/shown based on currentPage */}
      <View 
        style={{ 
          flex: 1,
          display: currentPage === 'friends' ? 'flex' : 'none'
        }}
      >
        <FriendsPage />
      </View>

      {/* Profile Page - Always rendered but hidden/shown based on currentPage */}
      <View 
        style={{ 
          flex: 1,
          display: currentPage === 'profile' ? 'flex' : 'none'
        }}
      >
        <ProfilePage />
      </View>

      {/* Record Page - Always rendered but hidden/shown based on currentPage */}
      <View 
        style={{ 
          flex: 1,
          display: currentPage === 'record' ? 'flex' : 'none'
        }}
      >
        <RecordPage />
      </View>

      {/* Login Page - Always rendered but hidden/shown based on currentPage */}
      <View 
        style={{ 
          flex: 1,
          display: currentPage === 'auth/login' ? 'flex' : 'none'
        }}
      >
        <AuthIndexPage />
      </View>

            {/* Login Page - Always rendered but hidden/shown based on currentPage */}
      <View 
        style={{ 
          flex: 1,
          display: currentPage === 'heatmap' ? 'flex' : 'none'
        }}
      >
        <HeatmapScreen />
      </View>


      {/* User Profile Page */}
      <View
        style={{ 
          flex: 1,
          display: currentPage === 'userProfile' ? 'flex' : 'none'
        }}
      >
        {pageParams?.userId && <UserProfile userId={pageParams.userId} />}
      </View>
    </View>
  );
}