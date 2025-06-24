import { PostProps } from "./post";

export type ProfilePageProps = {
    userId?: string;
    firstname: string;
    lastname: string;
    profileImageUrl?: string;
    bio?: string;
    location?: string;
    ridesCount?: number;
    followersCount?: number;
    followingCount?: number;
    isCurrentUser?: boolean;
    nationality?: string;
    myRides?: PostProps[];
}