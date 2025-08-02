
export type User = {
    id: string;
    created_at: string;

    firstname: string;
    lastname: string;
    email: string;
    nationality?: string;

    profile_image_url?: string;
    bio?: string;
    location?: string;

    followers_count?: number;
    following_count?: number;
}