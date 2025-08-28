import { createContext, useContext, ReactNode } from 'react';
import { useAllRidesEver } from '@/hooks/data/fetch/useAllRidesEver';
import { GroupedRidesRecord } from '@/types/rideData';


interface AllRidesEverContextType {
    rides: GroupedRidesRecord;
    loading: boolean;
    error: string | null;
    refetch: () => Promise<void>;
}

const AllRidesEverContext = createContext<AllRidesEverContextType | undefined>(undefined);

// Provider Component
export function AllRidesEverProvider({ children }: { children: ReactNode }) {
    const { rides, loading, error, refetch } = useAllRidesEver();

    return (
        <AllRidesEverContext.Provider value={{ rides, loading, error, refetch }}>
            {children}
        </AllRidesEverContext.Provider>
    );
}

// Hook to use the context
export function useAllRidesEverContext() {
    const context = useContext(AllRidesEverContext);
    if (context === undefined) {
        throw new Error('useAllRidesEverContext must be used within a AllRidesEverProvider');
    }
    return context;
}
