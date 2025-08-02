import { User } from "./user"
import { Ride } from "./ride"
import { RideData } from "./rideData";

export type Post = {
  imageUrls: string[];
  ride: Ride;
  ride_data: RideData[];
  total_likes: number;
  user: User;
}