import { createContext, useContext, ReactNode, useState } from 'react';
import { useTrails } from '@/hooks/data/fetch/useTrails';
import { Trail, TrailService } from '@/api/services/trailService';
import { useCurrentLocation } from '@/hooks/useCurrentLocation';

interface TrailsContextType {
    trails: Trail[];
    loading: boolean;
    error: string | null;
    refetch: () => Promise<void>;
    syncTrailsForCurrentLocation: () => Promise<boolean>;
}

const TrailsContext = createContext<TrailsContextType | undefined>(undefined);

// Provider Component
export function TrailsProvider({ children }: { children: ReactNode }) {
    let { 
        latitude, 
        longitude, 
        loading: locationLoading, 
        error: locationError, 
        permissionGranted 
    } = useCurrentLocation();
    if (!latitude) latitude = 0;
    if (!longitude) longitude = 0;


    const { trails, loading: trailsLoading, error: trailsError, refetch } = useTrails({
        location: { lng: longitude, lat: latitude, distance: 10000 },
        autoFetch: permissionGranted
    });

    const syncTrailsForCurrentLocation = async (): Promise<boolean> => {
        if (!latitude || !longitude) {
            console.error('No location available for trail sync');
            return false;
        }

        try {
            // Create bounds around current location (~10km radius)
            const latDelta = 0.045; // ~5km
            const lngDelta = 0.065; // ~5km (adjusted for latitude)
            
            const bounds = {
                south: latitude - latDelta,
                west: longitude - lngDelta,
                north: latitude + latDelta,
                east: longitude + lngDelta
            };

            console.log('Syncing trails for bounds:', bounds);
            const result = await TrailService.syncTrailsInBounds(bounds);
            
            if (result.success) {
                console.log(`Successfully synced ${result.total_inserted} trails`);
                // Refetch trails after sync
                await refetch();
                return true;
            } else {
                console.error('Trail sync failed:', result.message);
                return false;
            }
        } catch (error) {
            console.error('Error syncing trails:', error);
            return false;
        }
    };

    return (
        <TrailsContext.Provider value={{ trails, loading: trailsLoading, error: trailsError, refetch, syncTrailsForCurrentLocation }}>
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