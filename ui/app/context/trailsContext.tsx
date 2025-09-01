import { createContext, useContext, ReactNode } from 'react';
import { useTrails } from '@/hooks/data/fetch/useTrails';
import { Trail } from '@/api/services/trailService';

interface TrailsContextType {
    trails: Trail[];
    loading: boolean;
    error: string | null;
    refetch: () => Promise<void>;
}

const TrailsContext = createContext<TrailsContextType | undefined>(undefined);

// Provider Component
export function TrailsProvider({ children }: { children: ReactNode }) {
    const { trails, loading, error, refetch } = useTrails();

    return (
        <TrailsContext.Provider value={{ trails, loading, error, refetch }}>
            {children}
        </TrailsContext.Provider>
    );
}

// Hook to use the context
export function useTrailsContext() {
    const context = useContext(TrailsContext);
    if (context === undefined) {
        throw new Error('useTrailsContext must be used within a TrailsProvider');
    }
    return context;
}