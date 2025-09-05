import api from "../axios/axios-api";

export interface Trail {
    id: string;
    created_at: string;
    name: string;
    description: string;
    difficulty: string; // Note: matches database column name
    style: string;
    coordinates: number[][]; // [[lng, lat], [lng, lat], ...]
    created_by: string;
}

export interface TrailMatch {
    trail: Trail;
    confidence: number;
    match_percentage: number;
    trail_coverage: number;
    path_similarity: number;
    matched_points: number;
}

export interface CreateTrailRequest {
    name: string;
    description?: string;
    difficulty?: 'easy' | 'moderate' | 'hard';
    style?: 'xc' | 'enduro' | 'dh' | 'hiking' | 'mtb';
    coordinates: number[][];
}

export interface UpdateTrailRequest {
    name?: string;
    description?: string;
    difficulty?: 'easy' | 'moderate' | 'hard';
    style?: 'xc' | 'enduro' | 'dh' | 'hiking' | 'mtb';
    coordinates?: number[][];
}

export interface TrailSearchParams {
    limit?: number;
    offset?: number;
    search?: string;
    difficulty?: 'easy' | 'moderate' | 'hard';
    style?: 'xc' | 'enduro' | 'dh' | 'hiking' | 'mtb';
}

export interface LocationBasedSearchParams {
    lng: number;
    lat: number;
    distance?: number; // meters, default 10000
    difficulty?: 'easy' | 'moderate' | 'hard';
    style?: 'xc' | 'enduro' | 'dh' | 'hiking' | 'mtb';
}

export interface BoundsSearchParams {
    sw_lng: number;
    sw_lat: number;
    ne_lng: number;
    ne_lat: number;
    difficulty?: 'easy' | 'moderate' | 'hard';
    style?: 'xc' | 'enduro' | 'dh' | 'hiking' | 'mtb';
}

export interface TrailDetectionParams {
    coordinates: number[][];
    search_radius?: number; // meters, default 15000
    method?: 'distance' | 'bounds'; // default 'distance'
}

export class TrailService {

    /**
     * Sync Norwegian trails from OpenStreetMap (one-time operation)
     */
    static async syncNorwegianTrails(): Promise<{
        success: boolean;
        message: string;
        total_processed: number;
        total_inserted: number;
        errors: string[];
    }> {
        const response = await api.get(`trails/trails`);
        return response.data;
    }

    /**
     * Get all trails with optional filtering
     */
    static async getTrails(params: TrailSearchParams = {}): Promise<{
        success: boolean;
        trails: Trail[];
        count: number;
    }> {
        const searchParams = new URLSearchParams();
        
        if (params.limit) searchParams.append('limit', params.limit.toString());
        if (params.offset) searchParams.append('offset', params.offset.toString());
        if (params.search) searchParams.append('search', params.search);
        if (params.difficulty) searchParams.append('difficulty', params.difficulty);
        if (params.style) searchParams.append('style', params.style);

        const response = await api.get(`trails/?${searchParams.toString()}`);
        return response.data;
    }

    /**
     * Get a specific trail by ID
     */
    static async getTrail(trailId: string): Promise<{
        success: boolean;
        trail: Trail;
    }> {
        const response = await api.get(`trails/${trailId}`);
        return response.data;
    }

    /**
     * Create a new trail
     */
    static async createTrail(trailData: CreateTrailRequest): Promise<{
        success: boolean;
        trail: Trail;
        message: string;
    }> {
        const response = await api.post(`trails/`, trailData);
        return response.data;
    }

    /**
     * Update an existing trail
     */
    static async updateTrail(trailId: string, updates: UpdateTrailRequest): Promise<{
        success: boolean;
        trail: Trail;
        message: string;
    }> {
        const response = await api.put(`trails/${trailId}`, updates);
        return response.data;
    }

    /**
     * Delete a trail
     */
    static async deleteTrail(trailId: string): Promise<{
        success: boolean;
        message: string;
    }> {
        const response = await api.delete(`trails/${trailId}`);
        return response.data;
    }

    /**
     * Get trails within a distance from a point (OPTIMIZED)
     */
    static async getNearbyTrails(params: LocationBasedSearchParams): Promise<{
        success: boolean;
        trails: Trail[];
        count: number;
        search_center: { lng: number; lat: number };
        search_radius_meters: number;
    }> {
        const searchParams = new URLSearchParams();
        
        searchParams.append('lng', params.lng.toString());
        searchParams.append('lat', params.lat.toString());
        if (params.distance) searchParams.append('distance', params.distance.toString());
        if (params.difficulty) searchParams.append('difficulty', params.difficulty);
        if (params.style) searchParams.append('style', params.style);

        const response = await api.get(`trails/nearby?${searchParams.toString()}`);
        return response.data;
    }

    /**
     * Get trails within a bounding box (OPTIMIZED - ideal for map viewport)
     */
    static async getTrailsInBounds(params: BoundsSearchParams): Promise<{
        success: boolean;
        trails: Trail[];
        count: number;
        bounds: {
            southwest: { lng: number; lat: number };
            northeast: { lng: number; lat: number };
        };
    }> {
        const searchParams = new URLSearchParams();
        
        searchParams.append('sw_lng', params.sw_lng.toString());
        searchParams.append('sw_lat', params.sw_lat.toString());
        searchParams.append('ne_lng', params.ne_lng.toString());
        searchParams.append('ne_lat', params.ne_lat.toString());
        if (params.difficulty) searchParams.append('difficulty', params.difficulty);
        if (params.style) searchParams.append('style', params.style);

        const response = await api.get(`trails/bounds?${searchParams.toString()}`);
        return response.data;
    }

    /**
     * Detect which trails match ride coordinates (OPTIMIZED with spatial filtering)
     */
    static async detectTrailsForRide(params: TrailDetectionParams): Promise<{
        success: boolean;
        matches: TrailMatch[];
        count: number;
        method_used: string;
        search_radius_meters: number;
        optimization_enabled: boolean;
    }> {
        const response = await api.post(`trails/detect`, params);
        return response.data;
    }

    /**
     * Legacy method for backward compatibility
     */
    static async detectTrailsForRideSimple(coordinates: number[][]): Promise<{
        success: boolean;
        matches: TrailMatch[];
        count: number;
    }> {
        const result = await this.detectTrailsForRide({ coordinates });
        return {
            success: result.success,
            matches: result.matches,
            count: result.count
        };
    }

    /**
     * Helper method to convert ride data to coordinates format
     */
    static convertRideDataToCoordinates(rideData: any[]): number[][] {
        const coordinates: number[][] = [];
        
        for (const point of rideData) {
            if (point.coords && point.coords.longitude && point.coords.latitude) {
                coordinates.push([point.coords.longitude, point.coords.latitude]);
            }
        }
        
        return coordinates;
    }

    /**
     * Get trail name suggestions for a ride based on coordinates (OPTIMIZED)
     */
    static async getTrailSuggestionsForRide(rideData: any[], searchRadius?: number, method?: 'distance' | 'bounds'): Promise<TrailMatch[]> {
        const coordinates = this.convertRideDataToCoordinates(rideData);
        
        if (coordinates.length < 2) {
            return [];
        }

        try {
            const result = await this.detectTrailsForRide({
                coordinates,
                search_radius: searchRadius,
                method
            });
            return result.success ? result.matches : [];
        } catch (error) {
            console.error('Error getting trail suggestions:', error);
            return [];
        }
    }

    /**
     * Get the best trail match for a ride (highest confidence) (OPTIMIZED)
     */
    static async getBestTrailMatch(rideData: any[], minConfidence: number = 70, searchRadius?: number): Promise<TrailMatch | null> {
        const suggestions = await this.getTrailSuggestionsForRide(rideData, searchRadius);
        
        if (suggestions.length > 0 && suggestions[0].confidence >= minConfidence) {
            return suggestions[0];
        }
        
        return null;
    }

    /**
     * Get nearby trails for map display (OPTIMIZED for map viewport)
     */
    static async getTrailsForMapViewport(
        center: { lng: number; lat: number },
        distance: number = 10000,
        filters?: { difficulty?: string; style?: string }
    ): Promise<Trail[]> {
        try {
            const result = await this.getNearbyTrails({
                lng: center.lng,
                lat: center.lat,
                distance,
                difficulty: filters?.difficulty as any,
                style: filters?.style as any
            });
            return result.success ? result.trails : [];
        } catch (error) {
            console.error('Error getting trails for map viewport:', error);
            return [];
        }
    }

    /**
     * Get trails within map bounds (OPTIMIZED for bounding box queries)
     */
    static async getTrailsForMapBounds(
        bounds: { sw: { lng: number; lat: number }, ne: { lng: number; lat: number } },
        filters?: { difficulty?: string; style?: string }
    ): Promise<Trail[]> {
        try {
            const result = await this.getTrailsInBounds({
                sw_lng: bounds.sw.lng,
                sw_lat: bounds.sw.lat,
                ne_lng: bounds.ne.lng,
                ne_lat: bounds.ne.lat,
                difficulty: filters?.difficulty as any,
                style: filters?.style as any
            });
            return result.success ? result.trails : [];
        } catch (error) {
            console.error('Error getting trails for map bounds:', error);
            return [];
        }
    }

    /**
     * Format trail difficulty for display
     */
    static formatDifficulty(difficulty: string): string {
        switch (difficulty?.toLowerCase()) {
            case 'easy': return 'Easy';
            case 'moderate': return 'Moderate';
            case 'hard': return 'Hard';
            default: return 'Unknown';
        }
    }

    /**
     * Format trail style for display
     */
    static formatStyle(style: string): string {
        switch (style?.toLowerCase()) {
            case 'xc': return 'Cross Country';
            case 'enduro': return 'Enduro';
            case 'dh': return 'Downhill';
            case 'mtb': return 'Mountain Bike';
            case 'hiking': return 'Hiking';
            default: return style || 'Unknown';
        }
    }

    /**
     * Get trail color based on difficulty
     */
    static getTrailColor(difficulty: string): string {
        switch (difficulty?.toLowerCase()) {
            case 'easy': return '#22c55e'; // green
            case 'moderate': return '#eab308'; // yellow
            case 'hard': return '#ef4444'; // red
            default: return '#6b7280'; // gray
        }
    }
}