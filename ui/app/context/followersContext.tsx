import { createContext, useContext, ReactNode } from 'react';
import { useFollowers } from '@/hooks/data/fetch/useFollowers';
import { useFollowing } from '@/hooks/data/fetch/useFollowing';
import { FollowersData, FollowingData } from '@/types/followers';

interface FollowersContextType {
    followers: FollowersData;
    following: FollowingData;
    loadingFollowers: boolean;
    loadingFollowing: boolean;
    errorFollowers: string | null;
    errorFollowing: string | null;
    refetchFollowers: () => Promise<void>;
    refetchFollowing: () => Promise<void>;
    // Computed values for convenience
    followerCount: number;
    followingCount: number;
}

const FollowersContext = createContext<FollowersContextType | undefined>(undefined);

// Provider Component
export function FollowersProvider({ children }: { children: ReactNode }) {
    const { 
        followers, 
        loading: loadingFollowers, 
        error: errorFollowers, 
        refetch: refetchFollowers 
    } = useFollowers();
    
    const { 
        following, 
        loading: loadingFollowing, 
        error: errorFollowing, 
        refetch: refetchFollowing 
    } = useFollowing();

    // Computed values
    const followerCount = followers?.length || 0;
    const followingCount = following?.length || 0;

    return (
        <FollowersContext.Provider value={{ 
            followers,
            following,
            loadingFollowers,
            loadingFollowing,
            errorFollowers,
            errorFollowing,
            refetchFollowers,
            refetchFollowing,
            followerCount,
            followingCount
        }}>
            {children}
        </FollowersContext.Provider>
    );
}

// Hook to use the context
export function useFollowersContext() {
    const context = useContext(FollowersContext);
    if (context === undefined) {
        throw new Error('useFollowersContext must be used within a FollowersProvider');
    }
    return context;
}