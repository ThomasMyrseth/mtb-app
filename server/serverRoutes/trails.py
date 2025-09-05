from flask import request, jsonify, Blueprint
from auth.tokenUtils import requireSupabaseAuth
from services.osmService import OSMService
from db.trails.trailOperations import TrailOperations
from services.trailDetectionService import TrailDetectionService
import json

trails = Blueprint('trails', __name__, url_prefix='/trails')

@trails.route('/sync-bounds', methods=['GET', 'POST'])
def sync_trails_in_bounds():
    """
    Sync trails from OpenStreetMap within specified bounds
    Expected JSON body:
    {
        "bounds": {
            "south": latitude,
            "west": longitude, 
            "north": latitude,
            "east": longitude
        }
    }
    If no bounds provided, defaults to Oslo area
    """
    # data = request.get_json()
    # bounds = data.get('bounds') if data else None
    bounds = None
    
    if bounds:
        # Validate bounds
        required_keys = ['south', 'west', 'north', 'east']
        if not all(key in bounds for key in required_keys):
            return jsonify({
                "success": False,
                "message": "bounds must contain south, west, north, east coordinates"
            }), 400
            
        print(f"Starting trail sync for bounds: {bounds}")
    else:
        print("Starting trail sync for default area (Oslo)...")
    
    try:
        # Fetch trails from OpenStreetMap with bounds
        osm_trails = OSMService.fetch_trails_in_bounds(bounds)
    
        if not osm_trails:
            return jsonify({
                "success": False,
                "message": "No trails found from OpenStreetMap in specified area"
            }), 404
    except Exception as e:
        print(f"Error fetching trails from OSM: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching trails from OpenStreetMap",
            "error": str(e)
        }), 500
    
    print(f"Fetched {len(osm_trails)} trails from OSM")
        
    try:
        # Insert trails into database
        result = TrailOperations.insert_trails(osm_trails)
            
    except Exception as e:
        print(f"Error inserting trails: {e}")
        return jsonify({
            "success": False,
            "message": "Error inserting trails into database",
            "error": str(e)
        }), 500
        
    return jsonify({
        "success": result['success'],
        "message": f"Trail sync completed",
        "total_processed": result['total_processed'],
        "total_inserted": result['total_inserted'],
        "bounds_used": bounds or "Oslo (default)",
        "errors": result.get('errors', [])
    }), 200 if result['success'] else 500

@trails.route('/sync-norway', methods=['GET', 'POST'])
def sync_norwegian_trails():
    """
    Backwards compatibility endpoint - syncs Oslo trails
    """
    return sync_trails_in_bounds()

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
    Detect which trails match ride coordinates using optimized spatial queries
    Expected JSON body:
    {
        "coordinates": [[lng, lat], [lng, lat], ...], // ride GPS coordinates
        "search_radius": 15000, // optional: search radius in meters (default: 15km)
        "method": "distance" | "bounds" // optional: detection method (default: distance)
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
        
        # Get optional parameters
        search_radius = data.get('search_radius', 15000)  # default 15km
        method = data.get('method', 'distance')  # default to distance-based detection
        
        # Validate search radius
        if not isinstance(search_radius, int) or search_radius <= 0:
            return jsonify({
                "success": False,
                "message": "search_radius must be a positive integer (meters)"
            }), 400
        
        # Cap search radius for performance
        max_radius = 50000  # 50km max
        if search_radius > max_radius:
            search_radius = max_radius
            print(f"Search radius capped at {max_radius}m for performance")
        
        # Detect matching trails using specified method
        if method == 'bounds':
            # Use bounding box method - faster for long rides
            buffer_meters = min(search_radius, 10000)  # max 10km buffer for bounds
            trail_matches = TrailDetectionService.detect_trails_for_ride_with_bounds(
                coordinates, buffer_meters
            )
        else:
            # Use distance-based method - more accurate for circular searches
            trail_matches = TrailDetectionService.detect_trails_for_ride(
                coordinates, search_radius
            )
        
        return jsonify({
            "success": True,
            "matches": trail_matches,
            "count": len(trail_matches),
            "method_used": method,
            "search_radius_meters": search_radius,
            "optimization_enabled": True
        }), 200
        
    except Exception as e:
        print(f"Error detecting trails for ride: {e}")
        return jsonify({
            "success": False,
            "message": "Error detecting trails for ride",
            "error": str(e)
        }), 500

@trails.route('/nearby', methods=['GET'])
@requireSupabaseAuth  
def get_nearby_trails():
    """
    Get trails within a distance from a point
    Query parameters:
    - lng: longitude (required)
    - lat: latitude (required)  
    - distance: distance in meters (optional, default: 10000)
    - difficulty: filter by difficulty (optional)
    - style: filter by style (optional)
    """
    try:
        # Get required coordinates
        lng = request.args.get('lng', type=float)
        lat = request.args.get('lat', type=float)
        
        if lng is None or lat is None:
            return jsonify({
                "success": False,
                "message": "lng and lat parameters are required"
            }), 400
        
        # Get optional parameters
        distance = int(request.args.get('distance', 10000))
        difficulty = request.args.get('difficulty')
        style = request.args.get('style')

        print(f"Fetching trails near [{lng}, {lat}] within {distance}m, difficulty={difficulty}, style={style}")
        
        # Validate distance
        if distance <= 0 or distance > 100000:  # max 100km
            return jsonify({
                "success": False,
                "message": "distance must be between 1 and 100000 meters"
            }), 400
        
        # Get trails within distance
        trails_data = TrailOperations.get_trails_within_distance(
            lng=lng, 
            lat=lat, 
            distance_meters=distance,
            difficulty=difficulty,
            style=style
        )
        
        return jsonify({
            "success": True,
            "trails": trails_data,
            "count": len(trails_data),
            "search_center": {"lng": lng, "lat": lat},
            "search_radius_meters": distance
        }), 200
        
    except Exception as e:
        print(f"Error fetching nearby trails: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching nearby trails",
            "error": str(e)
        }), 500

@trails.route('/bounds', methods=['GET'])
@requireSupabaseAuth
def get_trails_in_bounds():
    """
    Get trails within a bounding box (useful for map viewport)
    Query parameters:
    - sw_lng: southwest longitude (required)
    - sw_lat: southwest latitude (required)
    - ne_lng: northeast longitude (required) 
    - ne_lat: northeast latitude (required)
    - difficulty: filter by difficulty (optional)
    - style: filter by style (optional)
    """
    try:
        # Get required bounding box coordinates
        sw_lng = request.args.get('sw_lng', type=float)
        sw_lat = request.args.get('sw_lat', type=float)
        ne_lng = request.args.get('ne_lng', type=float)
        ne_lat = request.args.get('ne_lat', type=float)
        
        if None in [sw_lng, sw_lat, ne_lng, ne_lat]:
            return jsonify({
                "success": False,
                "message": "sw_lng, sw_lat, ne_lng, and ne_lat parameters are required"
            }), 400
        
        # Validate bounds
        if sw_lng >= ne_lng or sw_lat >= ne_lat:
            return jsonify({
                "success": False,
                "message": "Invalid bounds: southwest must be less than northeast"
            }), 400
        
        # Get optional filters
        difficulty = request.args.get('difficulty')
        style = request.args.get('style')
        
        # Get trails in bounds
        trails_data = TrailOperations.get_trails_in_bounds(
            sw_lng=sw_lng, 
            sw_lat=sw_lat,
            ne_lng=ne_lng,
            ne_lat=ne_lat, 
            difficulty=difficulty,
            style=style
        )
        
        return jsonify({
            "success": True,
            "trails": trails_data,
            "count": len(trails_data),
            "bounds": {
                "southwest": {"lng": sw_lng, "lat": sw_lat},
                "northeast": {"lng": ne_lng, "lat": ne_lat}
            }
        }), 200
        
    except Exception as e:
        print(f"Error fetching trails in bounds: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching trails in bounds", 
            "error": str(e)
        }), 500