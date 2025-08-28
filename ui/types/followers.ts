export interface FollowRelationship {
  id: string;
  follower_user_id: string;
  user_being_followed: string;
  created_at: string;
}

export type FollowersData = FollowRelationship[];
export type FollowingData = FollowRelationship[];