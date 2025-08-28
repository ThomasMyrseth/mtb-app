import React, { useState, createContext, useContext, ReactNode } from 'react';
import { View } from 'react-native';

// Import your page components
import FeedPage from '@/app/feed/index';
import ProfilePage from '@/app/profile/index';
import RecordPage from '@/app/record/index';
import AuthIndexPage from '@/app/auth/login';
import HeatmapScreen from '@/app/heatmap';

type PageName = 'feed' | 'profile' | 'record' | 'auth/login' | 'heatmap';

interface PageBufferContextType {
  currentPage: PageName;
  setCurrentPage: (page: PageName) => void;
}

const PageBufferContext = createContext<PageBufferContextType | undefined>(undefined);

export function usePageBuffer() {
  const context = useContext(PageBufferContext);
  if (!context) {
    throw new Error('usePageBuffer must be used within PageBufferProvider');
  }
  return context;
}

interface PageBufferProviderProps {
  children: ReactNode;
  initialPage?: PageName;
}

export function PageBufferProvider({ children, initialPage = 'feed' }: PageBufferProviderProps) {
  const [currentPage, setCurrentPage] = useState<PageName>(initialPage);

  return (
    <PageBufferContext.Provider value={{ currentPage, setCurrentPage }}>
      {children}
    </PageBufferContext.Provider>
  );
}

export function PageBuffer() {
  const { currentPage } = usePageBuffer();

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
    </View>
  );
}