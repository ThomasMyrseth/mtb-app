import { createContext, useContext, ReactNode } from 'react';
import { useFeed } from '@/hooks/data/fetch/useFeed';
import { Post } from '@/types/post';


interface FeedContextType {
    myLatestPost: Post | null;
    posts: Post[];
    loading: boolean;
    error: string | null;
}

const FeedContext = createContext<FeedContextType | undefined>(undefined);

// Provider Component
export function FeedProvider({ children }: { children: ReactNode }) {
    const { myLatestPost, posts, loading, error } = useFeed();

    return (
        <FeedContext.Provider value={{ myLatestPost, posts, loading, error }}>
            {children}
        </FeedContext.Provider>
    );
}

// Hook to use the context
export function useFeedContext() {
    const context = useContext(FeedContext);
    if (context === undefined) {
        throw new Error('useFeedContext must be used within a FeedProvider');
    }
    return context;
}