import uuid
from typing import List, Dict, Any, Optional
from db.createClient import get_supabase
import logging

class TrailReviewOperations:
    """Database operations for trail reviews and images"""

    @staticmethod
    def add_or_update_review(trail_id: str, user_id: str, rating: Optional[int], difficulty: Optional[str]) -> bool:
        """
        Add or update a trail review (rating and/or difficulty)
        """
        supabase = get_supabase()
        try:
            # Upsert into trail_reviews based on unique constraint (trail_id, user_id)
            # Find if review exists
            review_res = supabase.table('trail_reviews').select('id').eq('trail_id', trail_id).eq('user_id', user_id).execute()
            
            payload = {}
            if rating is not None:
                payload['rating'] = rating
            if difficulty is not None:
                payload['difficulty'] = difficulty
                
            if not payload:
                return True # Nothing to update
                
            if review_res.data and len(review_res.data) > 0:
                # Update
                review_id = review_res.data[0]['id']
                supabase.table('trail_reviews').update(payload).eq('id', review_id).execute()
            else:
                # Insert
                payload['trail_id'] = trail_id
                payload['user_id'] = user_id
                supabase.table('trail_reviews').insert(payload).execute()
                
            return True
        except Exception as e:
            logging.error(f"Error adding/updating review: {e}")
            return False

    @staticmethod
    def add_images(trail_id: str, user_id: str, image_urls: List[str]) -> bool:
        supabase = get_supabase()
        try:
            payload = [
                {
                    'trail_id': trail_id,
                    'user_id': user_id,
                    'image_url': url
                }
                for url in image_urls
            ]
            if payload:
                supabase.table('trail_images').insert(payload).execute()
            return True
        except Exception as e:
            logging.error(f"Error adding trail images: {e}")
            return False

    @staticmethod
    def update_trail_averages(trail_id: str) -> None:
        """
        Recalculate and update the average_rating and average_difficulty on the trails table
        """
        supabase = get_supabase()
        try:
            # Get all reviews for trail
            reviews_res = supabase.table('trail_reviews').select('rating, difficulty').eq('trail_id', trail_id).execute()
            
            if not reviews_res.data:
                return
                
            ratings = [r['rating'] for r in reviews_res.data if r.get('rating') is not None]
            difficulties = [r['difficulty'] for r in reviews_res.data if r.get('difficulty') is not None]
            
            updates = {}
            
            if len(ratings) > 0:
                avg_rating = sum(ratings) / len(ratings)
                updates['average_rating'] = round(avg_rating, 2)
                
            if len(difficulties) > 0:
                # Calculate mode for difficulty
                from collections import Counter
                mode_diff = Counter(difficulties).most_common(1)[0][0]
                updates['average_difficulty'] = mode_diff
                
            if updates:
                supabase.table('trails').update(updates).eq('id', trail_id).execute()

        except Exception as e:
            logging.error(f"Error updating trail averages for {trail_id}: {e}")

    @staticmethod
    def update_trail_image_urls(trail_id: str) -> None:
        """
        Update the cached array of image_urls on the trails table (e.g. latest 20 images)
        """
        supabase = get_supabase()
        try:
            images_res = supabase.table('trail_images').select('image_url').eq('trail_id', trail_id).order('created_at', desc=True).limit(20).execute()
            
            if images_res.data:
                urls = [img['image_url'] for img in images_res.data]
                supabase.table('trails').update({'image_urls': urls}).eq('id', trail_id).execute()
        except Exception as e:
            logging.error(f"Error updating trail image urls for {trail_id}: {e}")

