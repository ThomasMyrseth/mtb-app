export interface Like {
  id: string;
  ride_id: string;
  liked_by: string;
  created_at?: string;
}

export interface LikeStatus {
  isLiked: boolean;
  likeCount: number;
  loading: boolean;
}