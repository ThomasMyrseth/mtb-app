import { Ride } from "./ride";

export interface ProfilePageProps {
  id: string;
  firstname: string;
  lastname: string;
  email: string;
  nationality?: string;
  profileImageUrl: string;
  bio?: string;
  location?: string;
  ridesCount: number;
  followersCount: number;
  followingCount: number;
  myRides?: Ride[];
}