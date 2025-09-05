import { useEffect, useState } from 'react';
import { TrailService, Trail, LocationBasedSearchParams, BoundsSearchParams } from '@/api/services/trailService';
import { useUserContext } from '@/app/context/userContext';

interface UseTrailsOptions {
  // Location-based fetching (OPTIMIZED)
  location?: {
    lng: number;
    lat: number;
    distance?: number;
  };
  // Bounds-based fetching (OPTIMIZED for maps)
  bounds?: {
    sw: { lng: number; lat: number };
    ne: { lng: number; lat: number };
  };
  // Traditional pagination (for when no location is provided)
  limit?: number;
  offset?: number;
  // Filters
  difficulty?: 'easy' | 'moderate' | 'hard';
  style?: 'xc' | 'enduro' | 'dh' | 'hiking' | 'mtb';
  search?: string;
  // Auto-fetch control
  autoFetch?: boolean;
}

export const useTrails = (options: UseTrailsOptions = {}) => {
  const { user } = useUserContext();
  const [trails, setTrails] = useState<Trail[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [searchInfo, setSearchInfo] = useState<{
    method: 'location' | 'bounds' | 'traditional';
    center?: { lng: number; lat: number };
    radius?: number;
    bounds?: { sw: { lng: number; lat: number }; ne: { lng: number; lat: number } };
  } | null>(null);

  const {
    location,
    bounds,
    limit = 100,
    offset = 0,
    difficulty,
    style,
    search,
    autoFetch = true
  } = options;

  const fetchTrails = async () => {
    // Only fetch if user is authenticated
    if (!user) {
      setTrails([]);
      setLoading(false);
      setError(null);
      return;
    }

    setLoading(true);
    setError(null);
    
    try {
      let response: any;
      let method: 'location' | 'bounds' | 'traditional' = 'traditional';

      if (location) {
        // OPTIMIZED: Location-based fetching
        method = 'location';
        const params: LocationBasedSearchParams = {
          lng: location.lng,
          lat: location.lat,
          distance: location.distance || 10000,
          difficulty,
          style
        };
        response = await TrailService.getNearbyTrails(params);
        setSearchInfo({
          method: 'location',
          center: { lng: location.lng, lat: location.lat },
          radius: location.distance || 10000
        });
        console.log(`Fetched ${response.trails?.length || 0} trails within ${location.distance || 10000}m of [${location.lng}, ${location.lat}]`);
      } else if (bounds) {
        // OPTIMIZED: Bounds-based fetching (ideal for maps)
        method = 'bounds';
        const params: BoundsSearchParams = {
          sw_lng: bounds.sw.lng,
          sw_lat: bounds.sw.lat,
          ne_lng: bounds.ne.lng,
          ne_lat: bounds.ne.lat,
          difficulty,
          style
        };
        response = await TrailService.getTrailsInBounds(params);
        setSearchInfo({
          method: 'bounds',
          bounds
        });
        console.log(`Fetched ${response.trails?.length || 0} trails within map bounds`);
      } else {
        // Traditional paginated fetching (fallback)
        response = await TrailService.getTrails({
          limit,
          offset,
          search,
          difficulty,
          style
        });
        setSearchInfo({ method: 'traditional' });
        console.log(`Fetched ${response.trails?.length || 0} trails (traditional pagination, limit: ${limit})`);
      }
      
      if (response.success) {
        setTrails(response.trails || []);
      } else {
        setError('Failed to fetch trails');
        setTrails([]);
      }
    } catch (err: any) {
      console.error('Error fetching trails:', err);
      setError(err.message || 'Failed to fetch trails');
      setTrails([]);
    } finally {
      setLoading(false);
    }
  };

  // Fetch trails when dependencies change
  useEffect(() => {
    if (autoFetch) {
      fetchTrails();
    }
  }, [
    user,
    location?.lng,
    location?.lat,
    location?.distance,
    bounds?.sw.lng,
    bounds?.sw.lat,
    bounds?.ne.lng,
    bounds?.ne.lat,
    limit,
    offset,
    difficulty,
    style,
    search,
    autoFetch
  ]);

  return { 
    trails, 
    loading, 
    error, 
    refetch: fetchTrails,
    searchInfo,
    // Helper methods for different use cases
    fetchNearby: (lng: number, lat: number, distance: number = 10000) => {
      // Update options and refetch
      return TrailService.getNearbyTrails({ lng, lat, distance, difficulty, style });
    },
    fetchInBounds: (sw: { lng: number; lat: number }, ne: { lng: number; lat: number }) => {
      return TrailService.getTrailsInBounds({ sw_lng: sw.lng, sw_lat: sw.lat, ne_lng: ne.lng, ne_lat: ne.lat, difficulty, style });
    }
  };
};

// Convenience hook for location-based trail fetching
export const useNearbyTrails = (lng: number, lat: number, distance: number = 10000, filters?: { difficulty?: string; style?: string }) => {
  return useTrails({
    location: { lng, lat, distance },
    difficulty: filters?.difficulty as any,
    style: filters?.style as any
  });
};

// Convenience hook for map-based trail fetching
export const useTrailsInBounds = (bounds: { sw: { lng: number; lat: number }; ne: { lng: number; lat: number } }, filters?: { difficulty?: string; style?: string }) => {
  return useTrails({
    bounds,
    difficulty: filters?.difficulty as any,
    style: filters?.style as any
  });
};