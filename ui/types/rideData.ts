
export type RideData = {
    id :number;
    created_at: string;
    ride_id: string;

    timestamp: string;
    latitude: number;
    longitude: number;
    altitude: number;
    accuracy: number;
    altitude_accuracy: number;
    heading: number;
    speed: number;
}

export type GroupedRidesRecord = Record<number, RideData[]>;
