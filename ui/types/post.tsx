export type PostProps = {
  id: string;
  firstname: string;
  lastname: string;
  title: string;
  description?: string;
  profileImageUrl?: string;
  imageUrls?: string[];
  location: string;
  speed: number;
  bestSpeed: number; 
  likes: number;
};