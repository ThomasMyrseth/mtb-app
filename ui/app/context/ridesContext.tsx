// contexts/UserContext.tsx
import { createContext, useContext, ReactNode } from 'react';
import { Post } from '@/types/post';
import { useRides } from '@/hooks/data/fetch/useRides';

interface RidesContextType {
    rides: Post[] | null;
    loading: boolean;
    error: string | null;
}

const RidesContext = createContext<RidesContextType | undefined>(undefined);

// Provider Component
export function RidesProvider({ children }: { children: ReactNode }) {
    const { rides, loading, error } = useRides();

    return (
        <RidesContext.Provider value={{ rides, loading, error }}>
            {children}
        </RidesContext.Provider>
    );
}

// Hook to use the context
export function useRidesContext() {
    const context = useContext(RidesContext);
    if (context === undefined) {
        throw new Error('useRidesContext must be used within a RidesProvider');
    }
    return context;
}