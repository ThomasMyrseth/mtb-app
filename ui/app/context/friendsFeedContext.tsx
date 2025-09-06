import { createContext, useContext, ReactNode } from 'react';
import { useFriendsFeed } from '@/hooks/data/fetch/useFriendsFeed';
import { Post } from '@/types/post';

interface FriendsFeedContextType {
    myLatestPost: Post | null;
    posts: Post[];
    loading: boolean;
    error: string | null;
}

const FriendsFeedContext = createContext<FriendsFeedContextType | undefined>(undefined);

// Provider Component
export function FriendsFeedProvider({ children }: { children: ReactNode }) {
    const { myLatestPost, posts, loading, error } = useFriendsFeed();

    return (
        <FriendsFeedContext.Provider value={{ myLatestPost, posts, loading, error }}>
            {children}
        </FriendsFeedContext.Provider>
    );
}

// Hook to use the context
export function useFriendsFeedContext() {
    const context = useContext(FriendsFeedContext);
    if (context === undefined) {
        throw new Error('useFriendsFeedContext must be used within a FriendsFeedProvider');
    }
    return context;
}