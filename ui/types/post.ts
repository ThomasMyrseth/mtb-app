import { User } from "./user"
import { Ride } from "./ride"
import { RideData } from "./rideData";

export type Trail = {
  id: string;
  name: string;
  description: string;
  difficulty: string;
  style: string;
  coordinates: number[][];
}

export type Post = {
  ride: Ride;
  ride_data: RideData[];
  trails: Trail[];
  total_likes: number;
  user: User;
}