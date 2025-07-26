

export type Ride = {
    id: string;
    created_at: string;
    user_id: string;
    
    title: string;
    descriptoon: string;
    location: string;

    distance: number;
    top_speed: number;
    duration: number;

    likes: number;
}