
export type RideData = {
    id :number;
    created_at: string;
    ride_id: number;
    latitude: number;
    longitude: number;
    altitude: number;
}

export type GroupedRidesRecord = Record<number, RideData[]>;
