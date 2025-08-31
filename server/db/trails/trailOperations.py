import datetime
import uuid
from xml.etree.ElementTree import tostring
from db.createClient import supabase
from typing import List, Dict, Any, Optional
import json

class TrailOperations:
    """Database operations for trail management"""
    
    @staticmethod
    def insert_trails(trails: List[Dict[str, Any]]) -> Dict[str, Any]:
        """
        Insert multiple trails into the trail_locations table
        
        Args:
            trails: List of trail dictionaries with name, description, difficulty, style, coordinates
            
        Returns:
            Dictionary with success status and details
        """
        try:
            # Prepare trail data for insertion
            trail_data = []
            for trail in trails:
                trail_record = {
                    'name': trail.get('name', 'unnamed trail'),
                    'description': trail.get('description', ''),
                    'difficulty': trail.get('difficulty', 'unknown'),  # Note: using 'difficulty' to match table
                    'style': trail.get('style', 'unknown'),
                    'coordinates': json.dumps(trail.get('coordinates', [])),  # Convert to JSON string
                    'osm_id': trail.get('osm_id', ''),
                    'osm_type': trail.get('osm_type', '')
                }
                trail_data.append(trail_record)
            
            # Insert trails in batches to avoid timeout
            batch_size = 50
            total_inserted = 0
            errors = []
            
            for i in range(0, len(trail_data), batch_size):
                batch = trail_data[i:i+batch_size]
                dataToBeInserted = []
                
                for trail in batch:
                    #supabase table format
                    t = {
                        'id': str(uuid.uuid4()),
                        'created_at': datetime.datetime.now(datetime.timezone.utc).isoformat(),
                        'name': trail.get('name', 'unnamed trail'),
                        'description': trail.get('description', ''),
                        'difficulty': trail.get('difficulty', 'unknown'),
                        'style': trail.get('style', 'unknown'),
                        'coordinates': trail.get('coordinates', '[]'),  # Already JSON string
                        'created_by': None,
                    }
                    dataToBeInserted.append(t)
                
                try:
                    result = supabase.table('trails').insert(dataToBeInserted).execute()
                    batch_count = len(dataToBeInserted)
                    total_inserted += batch_count
                    print(f"Inserted batch {i//batch_size + 1}: {batch_count} trails")

                except Exception as e:
                    error_msg = f"Error inserting batch {i//batch_size + 1}: {str(e)}"
                    errors.append(error_msg)
                    print(error_msg)
                    continue
            
            return {
                'success': True,
                'total_processed': len(trails),
                'total_inserted': total_inserted,
                'errors': errors
            }
            
        except Exception as e:
            return {
                'success': False,
                'error': str(e),
                'total_processed': len(trails),
                'total_inserted': 0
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
        try:
            result = supabase.table('trail_locations') \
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
        try:
            result = supabase.table('trail_locations') \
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
            print(f"Error fetching trail {trail_id}: {e}")
            return None
    
    @staticmethod
    def create_trail(name: str, description: str, difficulty: str, style: str, 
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
        try:
            trail_data = {
                'name': name,
                'description': description,
                'dificulty': difficulty,  # Note: using 'dificulty' to match table
                'style': style,
                'coordinates': json.dumps(coordinates),
                'created_by': created_by
            }
            
            result = supabase.table('trail_locations').insert(trail_data).execute()
            
            if result.data:
                trail = result.data[0]
                # Parse coordinates JSON
                trail['coordinates'] = coordinates
                return trail
            
            return None
            
        except Exception as e:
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
        try:
            # Convert coordinates to JSON string if present
            if 'coordinates' in updates:
                updates['coordinates'] = json.dumps(updates['coordinates'])
            
            result = supabase.table('trail_locations') \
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
        try:
            result = supabase.table('trail_locations') \
                .delete() \
                .eq('id', trail_id) \
                .execute()
            
            return len(result.data) > 0
            
        except Exception as e:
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
        try:
            # Start with base query
            db_query = supabase.table('trail_locations').select('*')
            
            # Add text search
            if query:
                db_query = db_query.or_(f'name.ilike.%{query}%,description.ilike.%{query}%')
            
            # Add filters
            if difficulty:
                db_query = db_query.eq('dificulty', difficulty)
                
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
            print(f"Error searching trails: {e}")
            return []