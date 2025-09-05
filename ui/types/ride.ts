
import { Trail } from "./post";

export type Ride = {
    id: string;
    created_at: string;
    user_id: string;
    
    title: string;
    description: string;
    location: string;

    distance: number;
    top_speed: number;
    started_at: string;
    ended_at: string;

    likes: number;
    imageUrls?: string[];
    is_public: boolean;
    trails?: Trail[];

}