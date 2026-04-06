from db.createClient import get_supabase
from typing import List, Dict, Any, Optional
import json

class RidesAtTrailsOperations:
    """Database operations for the rides_at_trails junction table"""
    
    @staticmethod
    def add_ride_to_trail(ride_id: str, trail_id: str) -> bool:
        supabase = get_supabase()
        """
        Add a ride-trail relationship
        
        Args:
            ride_id: ID of the ride
            trail_id: ID of the trail
            
        Returns:
            True if successful, False otherwise
        """
        try:
            result = supabase.table('rides_at_trails').insert({
                'ride_id': ride_id,
                'trail_id': trail_id
            }).execute()
            
            return len(result.data) > 0
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[ridesAtTrails.py] Error details: {e}", exc_info=True)
            print(f"🔴 [ridesAtTrails.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error adding ride {ride_id} to trail {trail_id}: {e}")
            return False
    
    @staticmethod
    def add_ride_to_multiple_trails(ride_id: str, trail_ids: List[str]) -> Dict[str, Any]:
        """
        Add a ride to multiple trails
        
        Args:
            ride_id: ID of the ride
            trail_ids: List of trail IDs
            
        Returns:
            Dictionary with success status and details
        """
        supabase = get_supabase()
        try:
            # Prepare data for batch insert
            entries = [
                {'ride_id': ride_id, 'trail_id': trail_id}
                for trail_id in trail_ids
            ]
            
            result = supabase.table('rides_at_trails').insert(entries).execute()
            
            return {
                'success': True,
                'inserted_count': len(result.data),
                'requested_count': len(trail_ids)
            }
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[ridesAtTrails.py] Error details: {e}", exc_info=True)
            print(f"🔴 [ridesAtTrails.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error adding ride {ride_id} to trails {trail_ids}: {e}")
            return {
                'success': False,
                'error': str(e),
                'inserted_count': 0,
                'requested_count': len(trail_ids)
            }
    
    @staticmethod
    def get_trails_for_ride(ride_id: str) -> List[Dict[str, Any]]:
        """
        Get all trails that a ride is associated with
        
        Args:
            ride_id: ID of the ride
            
        Returns:
            List of trail records
        """
        supabase = get_supabase()
        try:
            result = supabase.table('rides_at_trails') \
                .select('trail_id, trails(*)') \
                .eq('ride_id', ride_id) \
                .execute()
            
            trails = []
            for record in result.data:
                if record.get('trails'):
                    trail = record['trails']
                    # Parse coordinates JSON
                    if trail.get('coordinates'):
                        try:
                            trail['coordinates'] = json.loads(trail['coordinates'])
                        except json.JSONDecodeError:
                            trail['coordinates'] = []
                    trails.append(trail)
            
            return trails
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[ridesAtTrails.py] Error details: {e}", exc_info=True)
            print(f"🔴 [ridesAtTrails.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error getting trails for ride {ride_id}: {e}")
            return []
    
    @staticmethod
    def get_rides_for_trails(trail_ids: List[str]) -> List[Dict[str, Any]]:
        """
        Get all rides that are associated with multiple trails

        Args:
            trail_ids: List of trail IDs

        Returns:
            List of ride records
        """
        supabase = get_supabase()
        try:
            # Batch trail IDs to avoid URL length limits (50 IDs per batch)
            batch_size = 50
            all_rides = []
            seen_ride_ids = set()

            for i in range(0, len(trail_ids), batch_size):
                batch = trail_ids[i:i + batch_size]

                result = supabase.table('rides_at_trails') \
                    .select('ride_id, ride(*)') \
                    .in_('trail_id', batch) \
                    .execute()

                for record in result.data:
                    if record.get('ride'):
                        ride = record['ride']
                        # Deduplicate rides (same ride can be on multiple trails)
                        ride_id = ride.get('id')
                        if ride_id and ride_id not in seen_ride_ids:
                            seen_ride_ids.add(ride_id)
                            all_rides.append(ride)

            return all_rides

        except Exception as e:
            import logging
            import traceback
            logging.error(f"[ridesAtTrails.py] Error details: {e}", exc_info=True)
            print(f"🔴 [ridesAtTrails.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error getting rides for trails {trail_ids}: {e}")
            return []
    
    @staticmethod
    def remove_ride_from_trail(ride_id: str, trail_id: str) -> bool:
        """
        Remove a ride-trail relationship
        
        Args:
            ride_id: ID of the ride
            trail_id: ID of the trail
            
        Returns:
            True if successful, False otherwise
        """
        supabase = get_supabase()
        try:
            result = supabase.table('rides_at_trails') \
                .delete() \
                .eq('ride_id', ride_id) \
                .eq('trail_id', trail_id) \
                .execute()
            
            return len(result.data) > 0
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[ridesAtTrails.py] Error details: {e}", exc_info=True)
            print(f"🔴 [ridesAtTrails.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error removing ride {ride_id} from trail {trail_id}: {e}")
            return False
    
    @staticmethod
    def remove_all_trails_for_ride(ride_id: str) -> bool:
        """
        Remove all trail associations for a ride
        
        Args:
            ride_id: ID of the ride
            
        Returns:
            True if successful, False otherwise
        """
        supabase = get_supabase()
        try:
            result = supabase.table('rides_at_trails') \
                .delete() \
                .eq('ride_id', ride_id) \
                .execute()
            
            return True  # Success even if no records were deleted
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[ridesAtTrails.py] Error details: {e}", exc_info=True)
            print(f"🔴 [ridesAtTrails.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error removing all trails for ride {ride_id}: {e}")
            return False
    
    @staticmethod
    def update_ride_trail_associations(ride_id: str, trail_ids: List[str]) -> bool:
        """
        Update all trail associations for a ride (remove existing, add new)
        
        Args:
            ride_id: ID of the ride
            trail_ids: List of new trail IDs to associate
            
        Returns:
            True if successful, False otherwise
        """
        supabase = get_supabase()
        try:
            # First remove existing associations
            supabase.table('rides_at_trails') \
                .delete() \
                .eq('ride_id', ride_id) \
                .execute()
            
            # Add new associations if any
            if trail_ids:
                entries = [
                    {'ride_id': ride_id, 'trail_id': trail_id}
                    for trail_id in trail_ids
                ]
                
                supabase.table('rides_at_trails').insert(entries).execute()
            
            return True
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[ridesAtTrails.py] Error details: {e}", exc_info=True)
            print(f"🔴 [ridesAtTrails.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error updating trail associations for ride {ride_id}: {e}")
            return False
    
    @staticmethod
    def get_ride_trail_stats(ride_id: str) -> Dict[str, Any]:
        """
        Get statistics about a ride's trail associations
        
        Args:
            ride_id: ID of the ride
            
        Returns:
            Dictionary with trail statistics
        """
        try:
            trails = RidesAtTrailsOperations.get_trails_for_ride(ride_id)
            
            if not trails:
                return {
                    'trail_count': 0,
                    'difficulties': {},
                    'styles': {},
                    'trail_names': []
                }
            
            # Analyze trail characteristics
            difficulties = {}
            styles = {}
            trail_names = []
            
            for trail in trails:
                # Count difficulties
                difficulty = trail.get('difficulty', 'unknown')
                difficulties[difficulty] = difficulties.get(difficulty, 0) + 1
                
                # Count styles
                style = trail.get('style', 'unknown')
                styles[style] = styles.get(style, 0) + 1
                
                # Collect names
                trail_names.append(trail.get('name', 'Unknown Trail'))
            
            return {
                'trail_count': len(trails),
                'difficulties': difficulties,
                'styles': styles,
                'trail_names': trail_names
            }
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[ridesAtTrails.py] Error details: {e}", exc_info=True)
            print(f"🔴 [ridesAtTrails.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error getting trail stats for ride {ride_id}: {e}")
            return {
                'trail_count': 0,
                'difficulties': {},
                'styles': {},
                'trail_names': []
            }

    @staticmethod
    def getTrailsIHaveRidden(userId: str, limit : Optional[int] = 100):
        supabase = get_supabase()
        try:
            # Use RPC function to get trails user has ridden
            res = supabase.rpc('get_trails_ridden_by_user', {'user_id': userId, 'number_of_trails_limit': limit}).execute()

            # RPC returns JSON array directly
            data = res.data
            return data
        
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[ridesAtTrails.py] Error details: {e}", exc_info=True)
            print(f"🔴 [ridesAtTrails.py] CRITICAL ERROR:")
            traceback.print_exc()
            raise Exception(f"Error getting trails for user {userId}: {e}")