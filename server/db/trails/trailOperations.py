import datetime
import stat
import uuid
from db.createClient import get_supabase
from typing import List, Dict, Any, Optional
import json
from shapely.geometry import LineString

class TrailOperations:
    """Database operations for trail management"""


    @staticmethod
    def get_trail_names_within_distance(lng: float, lat: float, limit: int = 50) -> List[Dict[str, Any]]:
        """
        Get trail names within distance from a point, ordered by proximity.
        Returns trail data with best times, limited to the closest trails.

        Args:
            lng: Longitude of the point
            lat: Latitude of the point
            limit: Maximum number of trails to return (default: 50)

        Returns:
            List of trail data with id, name, has_ridden, my_position, best_time_ms, my_time_ms
        """
        supabase = get_supabase()
        try:
            result = supabase.rpc('get_trail_names_within_distance', {
                'p_lng': lng,
                'p_lat': lat,
                'p_limit': limit
            }).execute()

            data = result.data if result.data else []

            # Handle nested array if returned from jsonb
            if isinstance(data, list) and len(data) == 1 and isinstance(data[0], list):
                return data[0]

            return data

        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error getting trail names within distance: {e}")
            return []

    @staticmethod
    def insert_trails(trails: List[Dict[str, Any]], user_id: Optional[str]= None) -> Dict[str, Any]:
        """
        Insert multiple trails into the trails table
        
        Args:
            trails: List of trail dictionaries with name, description, difficulty, style, coordinates
            
        Returns:
            Dictionary with success status and details
        """
        supabase = get_supabase()
        try:
            # Prepare trail data for insertion
            trail_data = []
            inserted_trail_ids = []
            
            for trail in trails:
                trail_id = str(uuid.uuid4())
                trail_record = {
                    'name': trail.get('name', 'unnamed trail'),
                    'description': trail.get('description', ''),
                    'difficulty': trail.get('difficulty', 'unknown'),  # Note: using 'difficulty' to match table
                    'style': trail.get('style', 'unknown'),
                    'coordinates': trail.get('coordinates', []),  # <-- keep as list for JSONB
                    'osm_id': trail.get('osm_id', ''),
                    'osm_type': trail.get('osm_type', ''),
                    'created_by': user_id or '',
                }
                trail_data.append(trail_record)
                inserted_trail_ids.append(trail_id)
            
            # Insert trails in batches to avoid timeout
            batch_size = 50
            total_inserted = 0
            errors = []
            
            for i in range(0, len(trail_data), batch_size):
                batch = trail_data[i:i+batch_size]
                dataToBeInserted = []
                
                for j, trail in enumerate(batch):
                    trail_index = i + j
                    #supabase table format
                    t = {
                        'id': inserted_trail_ids[trail_index],
                        'created_at': datetime.datetime.now(datetime.timezone.utc).isoformat(),
                        'name': trail.get('name', 'unnamed trail'),
                        'description': trail.get('description', ''),
                        'difficulty': trail.get('difficulty', 'unknown'),
                        'style': trail.get('style', 'unknown'),
                        'coordinates': trail.get('coordinates', []),  # Pass as list for JSONB
                        'created_by': user_id,
                    }
                    dataToBeInserted.append(t)
                
                try:
                    print(f"Attempting to insert batch {i//batch_size + 1} with trail IDs: {[t['id'] for t in dataToBeInserted]}")
                    result = supabase.table('trails').insert(dataToBeInserted).execute()
                    # print(f"supabase insert response: {result}")
                    batch_count = len(dataToBeInserted)
                    total_inserted += batch_count
                    print(f"Successfully inserted batch {i//batch_size + 1}: {batch_count} trails")
                    print(f"Inserted trails with IDs: {[t['id'] for t in dataToBeInserted]}")
                    
                    # # Verify the trails were actually inserted
                    # for inserted_trail in dataToBeInserted:
                    #     check_result = supabase.table('trails').select('id').eq('id', inserted_trail['id']).execute()
                    #     if check_result.data:
                    #         print(f"Verified trail {inserted_trail['id']} exists in database")
                    #     else:
                    #         print(f"WARNING: Trail {inserted_trail['id']} not found in database immediately after insertion!")

                except Exception as e:
                    import logging
                    import traceback
                    logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
                    print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
                    traceback.print_exc()
                    error_msg = f"Error inserting batch {i//batch_size + 1}: {str(e)}"
                    errors.append(error_msg)
                    print("♦️", error_msg)
                    continue
            
            return {
                'success': True,
                'total_processed': len(trails),
                'total_inserted': total_inserted,
                'errors': errors,
                'trail_ids': inserted_trail_ids
            }
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            return {
                'success': False,
                'error': str(e),
                'total_processed': len(trails),
                'total_inserted': 0,
                'trail_ids': []
            }
    
    @staticmethod
    def get_all_trails(limit: int = 100, offset: int = 0) -> List[Dict[str, Any]]:
        """
        Retrieve all trails from database
        
        Args:
            limit: Maximum number of trails to return
            offset: Number of trails to skip
            
        Returns:
            List of trail records
        """
        supabase = get_supabase()
        try:
            result = supabase.table('trails') \
                .select('*') \
                .range(offset, offset + limit - 1) \
                .execute()
            
            trails = result.data
            
            # Parse coordinates JSON for each trail
            for trail in trails:
                if trail.get('coordinates'):
                    try:
                        trail['coordinates'] = json.loads(trail['coordinates'])
                    except json.JSONDecodeError:
                        trail['coordinates'] = []
            
            return trails
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error fetching trails: {e}")
            return []
    
    @staticmethod
    def get_trail_by_id(trail_id: str) -> Optional[Dict[str, Any]]:
        """
        Get a specific trail by ID
        
        Args:
            trail_id: UUID of the trail
            
        Returns:
            Trail record or None if not found
        """
        supabase = get_supabase()
        try:
            result = supabase.table('trails') \
                .select('*') \
                .eq('id', trail_id) \
                .execute()
            
            if result.data:
                trail = result.data[0]
                # Parse coordinates JSON
                if trail.get('coordinates'):
                    try:
                        trail['coordinates'] = json.loads(trail['coordinates'])
                    except json.JSONDecodeError:
                        trail['coordinates'] = []
                return trail
            
            return None
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error fetching trail {trail_id}: {e}")
            return None
    
    @staticmethod
    def create_trail(name: str, description: str, style: str, 
                    coordinates: List[List[float]], created_by: str) -> Optional[Dict[str, Any]]:
        """
        Create a new trail
        
        Args:
            name: Trail name
            description: Trail description
            difficulty: Difficulty level (easy, moderate, hard)
            style: Trail style (xc, enduro, dh, etc.)
            coordinates: List of [lng, lat] coordinate pairs
            created_by: User ID of creator
            
        Returns:
            Created trail record or None if failed
        """
        supabase = get_supabase()
        try:
            trail_data = {
                'name': name,
                'description': description,
                'style': style,
                'coordinates': coordinates,
                'created_by': created_by
            }
            
            result = supabase.table('trails').insert(trail_data).execute()
            
            if result.data:
                trail = result.data[0]
                # Parse coordinates JSON
                trail['coordinates'] = coordinates
                return trail
            
            return None
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error creating trail: {e}")
            return None
    
    @staticmethod
    def update_trail(trail_id: str, updates: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        """
        Update a trail
        
        Args:
            trail_id: UUID of the trail to update
            updates: Dictionary of fields to update
            
        Returns:
            Updated trail record or None if failed
        """
        supabase = get_supabase()
        try:
            # coordinates should be passed as list for JSONB (not JSON string)
            # The database trigger will convert to geom automatically

            result = supabase.table('trails') \
                .update(updates) \
                .eq('id', trail_id) \
                .execute()
            
            if result.data:
                trail = result.data[0]
                # Parse coordinates JSON
                if trail.get('coordinates'):
                    try:
                        trail['coordinates'] = json.loads(trail['coordinates'])
                    except json.JSONDecodeError:
                        trail['coordinates'] = []
                return trail
            
            return None
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error updating trail {trail_id}: {e}")
            return None
    
    @staticmethod
    def delete_trail(trail_id: str) -> bool:
        """
        Delete a trail
        
        Args:
            trail_id: UUID of the trail to delete
            
        Returns:
            True if deleted successfully, False otherwise
        """
        supabase = get_supabase()
        try:
            result = supabase.table('trails') \
                .delete() \
                .eq('id', trail_id) \
                .execute()
            
            return len(result.data) > 0
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error deleting trail {trail_id}: {e}")
            return False
    
    @staticmethod
    def search_trails(query: str, difficulty: Optional[str] = None, 
                     style: Optional[str] = None) -> List[Dict[str, Any]]:
        """
        Search trails by name/description and filters
        
        Args:
            query: Search query for name/description
            difficulty: Optional difficulty filter
            style: Optional style filter
            
        Returns:
            List of matching trail records
        """
        supabase = get_supabase()
        try:
            # Start with base query
            db_query = supabase.table('trails').select('*')
            
            # Add text search
            if query:
                db_query = db_query.or_(f'name.ilike.%{query}%,description.ilike.%{query}%')
            
            # Add filters
            if difficulty:
                db_query = db_query.eq('difficulty', difficulty)
                
            if style:
                db_query = db_query.eq('style', style)
            
            result = db_query.execute()
            trails = result.data
            
            # Parse coordinates JSON for each trail
            for trail in trails:
                if trail.get('coordinates'):
                    try:
                        trail['coordinates'] = json.loads(trail['coordinates'])
                    except json.JSONDecodeError:
                        trail['coordinates'] = []
            
            return trails
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error searching trails: {e}")
            return []
    
    @staticmethod
    def get_trails_within_distance(lng: float, lat: float, distance_meters: int = 10000,
                                 difficulty: Optional[str] = None, 
                                 style: Optional[str] = None) -> List[Dict[str, Any]]:
        """
        Get trails within a specified distance from a point using PostGIS spatial queries
        
        Args:
            lng: Longitude of the starting point
            lat: Latitude of the starting point  
            distance_meters: Search radius in meters (default: 10km)
            difficulty: Optional difficulty filter
            style: Optional style filter
            
        Returns:
            List of trails within distance, sorted by proximity
        """
        supabase = get_supabase()
        try:
            # Call the PostGIS function for spatial query
            result = supabase.rpc('get_trails_within_distance', {
                'start_lng': lng,
                'start_lat': lat,
                'distance_meters': distance_meters
            }).execute()
            
            trails = result.data if result.data else []
            
            # Apply additional filters if specified
            if difficulty or style:
                filtered_trails = []
                for trail in trails:
                    if difficulty and trail.get('difficulty') != difficulty:
                        continue
                    if style and trail.get('style') != style:
                        continue
                    filtered_trails.append(trail)
                trails = filtered_trails
            
            # Parse coordinates for each trail (already parsed from PostGIS JSONB)
            for trail in trails:
                if trail.get('coordinates'):
                    # PostGIS returns JSONB as parsed objects, not strings
                    if isinstance(trail['coordinates'], str):
                        try:
                            trail['coordinates'] = json.loads(trail['coordinates'])
                        except json.JSONDecodeError:
                            trail['coordinates'] = []
                    # If it's already a list/array, keep it as is
            
            return trails
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error getting trails within distance: {e}")
            return []
    
    @staticmethod
    def get_trails_in_bounds(sw_lng: float, sw_lat: float, ne_lng: float, ne_lat: float,
                           difficulty: Optional[str] = None, 
                           style: Optional[str] = None) -> List[Dict[str, Any]]:
        """
        Get trails within a bounding box using PostGIS spatial queries
        Useful for map viewport queries
        
        Args:
            sw_lng: Southwest longitude
            sw_lat: Southwest latitude
            ne_lng: Northeast longitude
            ne_lat: Northeast latitude
            difficulty: Optional difficulty filter
            style: Optional style filter
            
        Returns:
            List of trails within the bounding box
        """
        supabase = get_supabase()
        try:
            # Call the PostGIS function for bounding box query
            result = supabase.rpc('get_trails_in_bounds', {
                'sw_lng': sw_lng,
                'sw_lat': sw_lat,
                'ne_lng': ne_lng,
                'ne_lat': ne_lat
            }).execute()
            
            trails = result.data if result.data else []
            
            # Apply additional filters if specified
            if difficulty or style:
                filtered_trails = []
                for trail in trails:
                    if difficulty and trail.get('difficulty') != difficulty:
                        continue
                    if style and trail.get('style') != style:
                        continue
                    filtered_trails.append(trail)
                trails = filtered_trails
            
            # Parse coordinates for each trail (already parsed from PostGIS JSONB)
            for trail in trails:
                if trail.get('coordinates'):
                    # PostGIS returns JSONB as parsed objects, not strings
                    if isinstance(trail['coordinates'], str):
                        try:
                            trail['coordinates'] = json.loads(trail['coordinates'])
                        except json.JSONDecodeError:
                            trail['coordinates'] = []
                    # If it's already a list/array, keep it as is
            
            return trails
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error getting trails in bounds: {e}")
            return []
    
    @staticmethod
    def get_trails_for_detection(lng: float, lat: float, search_radius_meters: int = 15000) -> List[Dict[str, Any]]:
        """
        Optimized method specifically for trail detection
        Gets trails within radius with minimal data transfer
        
        Args:
            lng: Starting longitude of the ride
            lat: Starting latitude of the ride
            search_radius_meters: Search radius in meters (default: 15km for trail detection)
            
        Returns:
            List of trails within radius, optimized for detection processing
        """
        supabase = get_supabase()
        try:
            # Use spatial query to get only relevant trails
            result = supabase.rpc('get_trails_within_distance', {
                'start_lng': lng,
                'start_lat': lat,
                'distance_meters': search_radius_meters
            }).execute()
            
            trails = result.data if result.data else []
            
            # Parse coordinates for each trail (already parsed from PostGIS JSONB)
            for trail in trails:
                if trail.get('coordinates'):
                    # PostGIS returns JSONB as parsed objects, not strings
                    if isinstance(trail['coordinates'], str):
                        try:
                            trail['coordinates'] = json.loads(trail['coordinates'])
                        except json.JSONDecodeError:
                            trail['coordinates'] = []
                    # If it's already a list/array, keep it as is
                        
                # Add distance_from_start for debugging/optimization
                # The distance is already calculated by the PostGIS function
            
            return trails
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error getting trails for detection: {e}")
            # Fallback to old method if spatial query fails
            print("Falling back to non-spatial query...")
            return TrailOperations.get_all_trails(limit=1000)

    @staticmethod
    def get_ridden_trails(ride_coordinates: List[List[float]], 
                          min_coverage: float = 0.5, 
                          match_tolerance_meters: int = 20
                        ) -> List[Dict[str, Any]]:
        """
        Detect which trails a ride matches using the PostGIS SQL function.
        
        Args:
            ride_coordinates: List of [lng, lat] coordinate pairs
            min_coverage: Minimum trail coverage ratio (0-1)
            match_tolerance_meters: Distance threshold for matching points
            sample_step_meters: Distance between sample points on the trail
            
        Returns:
            List of matching trails with matching points and coverage ratio
        """
        supabase = get_supabase()
        try:
            # Convert coordinates to GeoJSON LineString format for PostGIS
            line = LineString(ride_coordinates)
            wkt = line.wkt
   
            # Call the get_ridden_trails SQL function via RPC
            result = supabase.rpc('get_ridden_trails', {
                'p_ride_geom': wkt,
                'p_min_coverage': min_coverage,
                'p_match_tolerance_meters': match_tolerance_meters,
            }).execute()
            
            return result.data if result.data else []
            
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error calling get_ridden_trails: {e}")
            return []

    @staticmethod
    def getAllTrailIdsAndNames():
        supabase = get_supabase()
        try:
            res = supabase.rpc('get_all_trails_with_best_times').execute()
            print(f"🔍 DEBUG: res.data type: {type(res.data)}")
            print(f"🔍 DEBUG: res.data content (first 100 chars): {str(res.data)[:100]}")

            # When PostgreSQL RETURNS jsonb, Supabase returns the jsonb value directly in res.data
            # But since our function returns a single jsonb value (which is an array), we need to check the structure
            data = res.data if res.data else []

            # If res.data is a list with a single element that's also a list, unwrap it
            if isinstance(data, list) and len(data) == 1 and isinstance(data[0], list):
                print("🔍 DEBUG: Unwrapping nested array")
                return data[0]

            return data
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error getting trail IDs and names: {e}")
            return []

    @staticmethod
    def get_trails_in_tile(z: int, x: int, y: int) -> List[Dict[str, Any]]:
        """
        Get trails that intersect with a tile's bounding box.
        Uses the PostGIS function get_trails_in_tile.

        Args:
            z: Tile zoom level
            x: Tile X coordinate
            y: Tile Y coordinate

        Returns:
            List of trails with geometry in WKT format
        """
        supabase = get_supabase()
        try:
            result = supabase.rpc('get_trails_in_tile', {
                'tile_z': z,
                'tile_x': x,
                'tile_y': y
            }).execute()

            return result.data if result.data else []

        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error getting trails in tile z={z}, x={x}, y={y}: {e}")
            return []

    @staticmethod
    def get_trail_at_point(lat: float, lng: float, tolerance_meters: float = 50.0) -> Optional[Dict[str, Any]]:
        """
        Get the nearest trail to a point within a tolerance.
        Uses the PostGIS function get_trail_at_point.

        Args:
            lat: Latitude of the point
            lng: Longitude of the point
            tolerance_meters: Search radius in meters (default 50m)

        Returns:
            Trail data or None if no trail found within tolerance
        """
        supabase = get_supabase()
        try:
            result = supabase.rpc('get_trail_at_point', {
                'p_lat': lat,
                'p_lng': lng,
                'p_tolerance_meters': tolerance_meters
            }).execute()

            if result.data and len(result.data) > 0:
                trail = result.data[0]
                # Parse coordinates if needed
                if trail.get('coordinates'):
                    if isinstance(trail['coordinates'], str):
                        try:
                            trail['coordinates'] = json.loads(trail['coordinates'])
                        except json.JSONDecodeError:
                            trail['coordinates'] = []
                return trail

            return None

        except Exception as e:
            import logging
            import traceback
            logging.error(f"[trailOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [trailOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error getting trail at point lat={lat}, lng={lng}: {e}")
            return None