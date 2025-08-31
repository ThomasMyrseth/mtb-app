from flask import request, jsonify, Blueprint
from auth.tokenUtils import requireSupabaseAuth
from services.osmService import OSMService
from db.trails.trailOperations import TrailOperations
from services.trailDetectionService import TrailDetectionService
import json

trails = Blueprint('trails', __name__, url_prefix='/trails')

@trails.route('/sync-norway', methods=['POST'])
def sync_norwegian_trails():
    """
    One-time sync to populate database with Norwegian trails from OpenStreetMap
    This endpoint fetches trails from OSM and inserts them into Supabase
    """
    try:
        print("Starting Norwegian trail sync from OpenStreetMap...")
        
        # Fetch trails from OpenStreetMap
        osm_trails = OSMService.fetch_trails_in_norway()
        
        if not osm_trails:
            return jsonify({
                "success": False,
                "message": "No trails found from OpenStreetMap"
            }), 404
        
        print(f"Fetched {len(osm_trails)} trails from OSM")
        
        # Insert trails into database
        result = TrailOperations.insert_trails(osm_trails)
        
        return jsonify({
            "success": result['success'],
            "message": f"Trail sync completed",
            "total_processed": result['total_processed'],
            "total_inserted": result['total_inserted'],
            "errors": result.get('errors', [])
        }), 200 if result['success'] else 500
        
    except Exception as e:
        print(f"Error syncing Norwegian trails: {e}")
        return jsonify({
            "success": False,
            "message": "Error syncing trails from OpenStreetMap",
            "error": str(e)
        }), 500

@trails.route('/', methods=['GET'])
@requireSupabaseAuth
def get_trails():
    """
    Get all trails with optional filtering
    Query parameters:
    - limit: number of trails to return (default: 100)
    - offset: number of trails to skip (default: 0)
    - search: search query for name/description
    - difficulty: filter by difficulty (easy, moderate, hard)
    - style: filter by style (xc, enduro, dh, etc.)
    """
    try:
        # Get query parameters
        limit = int(request.args.get('limit', 100))
        offset = int(request.args.get('offset', 0))
        search = request.args.get('search')
        difficulty = request.args.get('difficulty')
        style = request.args.get('style')
        
        # Search with filters if provided
        if search or difficulty or style:
            trails_data = TrailOperations.search_trails(
                query=search or '',
                difficulty=difficulty,
                style=style
            )
        else:
            # Get all trails with pagination
            trails_data = TrailOperations.get_all_trails(limit=limit, offset=offset)

        print(f"searched trails data, found {len(trails_data)} trails")
        
        return jsonify({
            "success": True,
            "trails": trails_data,
            "count": len(trails_data)
        }), 200
        
    except Exception as e:
        print(f"Error fetching trails: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching trails",
            "error": str(e)
        }), 500

@trails.route('/<trail_id>', methods=['GET'])
@requireSupabaseAuth
def get_trail(trail_id):
    """Get a specific trail by ID"""
    try:
        trail = TrailOperations.get_trail_by_id(trail_id)
        
        if not trail:
            return jsonify({
                "success": False,
                "message": "Trail not found"
            }), 404
        
        return jsonify({
            "success": True,
            "trail": trail
        }), 200
        
    except Exception as e:
        print(f"Error fetching trail {trail_id}: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching trail",
            "error": str(e)
        }), 500

@trails.route('/', methods=['POST'])
@requireSupabaseAuth
def create_trail():
    """
    Create a new trail
    Expected JSON body:
    {
        "name": "Trail Name",
        "description": "Trail description",
        "difficulty": "easy|moderate|hard",
        "style": "xc|enduro|dh|hiking",
        "coordinates": [[lng, lat], [lng, lat], ...]
    }
    """
    try:
        data = request.get_json()
        user_id = request.uid
        
        # Validate required fields
        required_fields = ['name', 'coordinates']
        for field in required_fields:
            if not data.get(field):
                return jsonify({
                    "success": False,
                    "message": f"Missing required field: {field}"
                }), 400
        
        # Validate coordinates
        coordinates = data['coordinates']
        if not isinstance(coordinates, list) or len(coordinates) < 2:
            return jsonify({
                "success": False,
                "message": "Coordinates must be an array of at least 2 points"
            }), 400
        
        # Create trail
        trail = TrailOperations.create_trail(
            name=data['name'],
            description=data.get('description', ''),
            difficulty=data.get('difficulty', 'easy'),
            style=data.get('style', 'xc'),
            coordinates=coordinates,
            created_by=user_id
        )
        
        if not trail:
            return jsonify({
                "success": False,
                "message": "Failed to create trail"
            }), 500
        
        return jsonify({
            "success": True,
            "trail": trail,
            "message": "Trail created successfully"
        }), 201
        
    except Exception as e:
        print(f"Error creating trail: {e}")
        return jsonify({
            "success": False,
            "message": "Error creating trail",
            "error": str(e)
        }), 500

@trails.route('/<trail_id>', methods=['PUT'])
@requireSupabaseAuth
def update_trail(trail_id):
    """
    Update an existing trail
    Expected JSON body can contain any of:
    {
        "name": "New Trail Name",
        "description": "New description",
        "difficulty": "easy|moderate|hard",
        "style": "xc|enduro|dh|hiking",
        "coordinates": [[lng, lat], [lng, lat], ...]
    }
    """
    try:
        data = request.get_json()
        
        # Validate coordinates if provided
        if 'coordinates' in data:
            coordinates = data['coordinates']
            if not isinstance(coordinates, list) or len(coordinates) < 2:
                return jsonify({
                    "success": False,
                    "message": "Coordinates must be an array of at least 2 points"
                }), 400
        
        # Update trail
        trail = TrailOperations.update_trail(trail_id, data)
        
        if not trail:
            return jsonify({
                "success": False,
                "message": "Trail not found or update failed"
            }), 404
        
        return jsonify({
            "success": True,
            "trail": trail,
            "message": "Trail updated successfully"
        }), 200
        
    except Exception as e:
        print(f"Error updating trail {trail_id}: {e}")
        return jsonify({
            "success": False,
            "message": "Error updating trail",
            "error": str(e)
        }), 500

@trails.route('/<trail_id>', methods=['DELETE'])
@requireSupabaseAuth
def delete_trail(trail_id):
    """Delete a trail"""
    try:
        success = TrailOperations.delete_trail(trail_id)
        
        if not success:
            return jsonify({
                "success": False,
                "message": "Trail not found or delete failed"
            }), 404
        
        return jsonify({
            "success": True,
            "message": "Trail deleted successfully"
        }), 200
        
    except Exception as e:
        print(f"Error deleting trail {trail_id}: {e}")
        return jsonify({
            "success": False,
            "message": "Error deleting trail",
            "error": str(e)
        }), 500

@trails.route('/detect', methods=['POST'])
@requireSupabaseAuth
def detect_trails_for_ride():
    """
    Detect which trails match ride coordinates
    Expected JSON body:
    {
        "coordinates": [[lng, lat], [lng, lat], ...] // ride GPS coordinates
    }
    """
    try:
        data = request.get_json()
        
        # Validate coordinates
        coordinates = data.get('coordinates', [])
        if not coordinates or len(coordinates) < 2:
            return jsonify({
                "success": False,
                "message": "Coordinates must be an array of at least 2 points"
            }), 400
        
        # Detect matching trails
        trail_matches = TrailDetectionService.detect_trails_for_ride(coordinates)
        
        return jsonify({
            "success": True,
            "matches": trail_matches,
            "count": len(trail_matches)
        }), 200
        
    except Exception as e:
        print(f"Error detecting trails for ride: {e}")
        return jsonify({
            "success": False,
            "message": "Error detecting trails for ride",
            "error": str(e)
        }), 500