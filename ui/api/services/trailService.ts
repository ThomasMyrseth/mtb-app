import { axiosInstance } from '../axios/axios-api';

export interface Trail {
    id: string;
    created_at: string;
    name: string;
    description: string;
    dificulty: string; // Note: matches database column name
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

export class TrailService {
    private static baseUrl = '/trails';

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
        const response = await axiosInstance.post(`${this.baseUrl}/sync-norway`);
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

        const response = await axiosInstance.get(
            `${this.baseUrl}/?${searchParams.toString()}`
        );
        return response.data;
    }

    /**
     * Get a specific trail by ID
     */
    static async getTrail(trailId: string): Promise<{
        success: boolean;
        trail: Trail;
    }> {
        const response = await axiosInstance.get(`${this.baseUrl}/${trailId}`);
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
        const response = await axiosInstance.post(`${this.baseUrl}/`, trailData);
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
        const response = await axiosInstance.put(`${this.baseUrl}/${trailId}`, updates);
        return response.data;
    }

    /**
     * Delete a trail
     */
    static async deleteTrail(trailId: string): Promise<{
        success: boolean;
        message: string;
    }> {
        const response = await axiosInstance.delete(`${this.baseUrl}/${trailId}`);
        return response.data;
    }

    /**
     * Detect which trails match ride coordinates
     */
    static async detectTrailsForRide(coordinates: number[][]): Promise<{
        success: boolean;
        matches: TrailMatch[];
        count: number;
    }> {
        const response = await axiosInstance.post(`${this.baseUrl}/detect`, {
            coordinates
        });
        return response.data;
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
     * Get trail name suggestions for a ride based on coordinates
     */
    static async getTrailSuggestionsForRide(rideData: any[]): Promise<TrailMatch[]> {
        const coordinates = this.convertRideDataToCoordinates(rideData);
        
        if (coordinates.length < 2) {
            return [];
        }

        try {
            const result = await this.detectTrailsForRide(coordinates);
            return result.success ? result.matches : [];
        } catch (error) {
            console.error('Error getting trail suggestions:', error);
            return [];
        }
    }

    /**
     * Get the best trail match for a ride (highest confidence)
     */
    static async getBestTrailMatch(rideData: any[], minConfidence: number = 70): Promise<TrailMatch | null> {
        const suggestions = await this.getTrailSuggestionsForRide(rideData);
        
        if (suggestions.length > 0 && suggestions[0].confidence >= minConfidence) {
            return suggestions[0];
        }
        
        return null;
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