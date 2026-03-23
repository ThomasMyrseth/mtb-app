import uuid
from typing import List, Dict, Any, Optional
from db.createClient import get_supabase
import logging

class TrailReviewOperations:
    """Database operations for trail reviews and images"""

    @staticmethod
    def add_or_update_review(trail_id: str, user_id: str, rating: Optional[int], difficulty: Optional[int], flowiness: Optional[int], roughness :Optional[int], speedyness :Optional[int], has_jumps: Optional[bool], crowdiness: Optional[int], review: Optional[str]) -> bool:
        """
        Add or update a trail review (rating and/or difficulty)
        """
        print("\n\n ADDING REVIEW \n\n")
        supabase = get_supabase()
        try:
            # Upsert into trail_reviews based on unique constraint (trail_id, user_id)
            
            payload = {}
            if rating is not None:
                payload['rating'] = rating
            if difficulty is not None:
                payload['difficulty'] = difficulty
            if flowiness is not None:
                payload['flowiness'] = flowiness
            if roughness is not None:
                payload['roughness'] = roughness
            if speedyness is not None:
                payload['speedyness'] = speedyness
            if has_jumps is not None:
                payload['has_jumps'] = has_jumps
            if crowdiness is not None:
                payload['crowdiness'] = crowdiness
            if review is not None:
                payload['review'] = review
                
            if not payload:
                return True # Nothing to update
                
            # Find if review exists
            review_res = supabase.table('trail_reviews').select('id').eq('trail_id', trail_id).eq('user_id', user_id).execute()
            
            if review_res.data and len(review_res.data) > 0:
                # Update
                review_id = review_res.data[0]['id']
                supabase.table('trail_reviews').update(payload).eq('id', review_id).execute()
                print(f"updated review {review_id} with payload: ", payload)
            else:
                # Insert
                payload['trail_id'] = trail_id
                payload['user_id'] = user_id
                supabase.table('trail_reviews').insert(payload).execute()
                print("added review with payload: ", payload)
                
            # Recalculate averages
            TrailReviewOperations.update_trail_averages(trail_id)
                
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
            reviews_res = supabase.table('trail_reviews').select('rating, difficulty, flowiness, roughness, speedyness, has_jumps, crowdiness').eq('trail_id', trail_id).execute()
            
            if not reviews_res.data:
                return
                
            ratings = [r['rating'] for r in reviews_res.data if r.get('rating') is not None]
            difficulties = [r['difficulty'] for r in reviews_res.data if r.get('difficulty') is not None]
            flowiness_vals = [r['flowiness'] for r in reviews_res.data if r.get('flowiness') is not None]
            roughness_vals = [r['roughness'] for r in reviews_res.data if r.get('roughness') is not None]
            speedyness_vals = [r['speedyness'] for r in reviews_res.data if r.get('speedyness') is not None]
            crowdiness_vals = [r['crowdiness'] for r in reviews_res.data if r.get('crowdiness') is not None]
            has_jumps_vals = [r['has_jumps'] for r in reviews_res.data if r.get('has_jumps') is not None]
            
            updates = {}
            
            def calculate_avg(vals):
                if not vals: return None
                return round(sum(vals) / len(vals), 2)

            if ratings:
                updates['average_rating'] = calculate_avg(ratings)
                
            if difficulties:
                from collections import Counter
                mode_diff = Counter(difficulties).most_common(1)[0][0]
                updates['average_difficulty'] = mode_diff
            
            if flowiness_vals:
                updates['average_flowiness'] = calculate_avg(flowiness_vals)
            
            if roughness_vals:
                updates['average_roughness'] = calculate_avg(roughness_vals)
            
            if speedyness_vals:
                updates['average_speedyness'] = calculate_avg(speedyness_vals)
            
            if crowdiness_vals:
                updates['average_crowdiness'] = calculate_avg(crowdiness_vals)
            
            if has_jumps_vals:
                # Majority vote for jumps
                jumps_count = sum(1 for v in has_jumps_vals if v)
                updates['has_jumps'] = jumps_count > (len(has_jumps_vals) / 2)
                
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

