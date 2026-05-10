from flask import request, jsonify, Blueprint, Response
import logging
import math
import io
import time
from collections import OrderedDict
from auth.requireSupabaseAuth import requireSupabaseAuth
from serverRoutes import user
from services.osmService import OSMService
from db.trails.trailOperations import TrailOperations
from services.trailDetectionService import TrailDetectionService
from db.trails.ridesAtTrails import RidesAtTrailsOperations
from db.trails.trailReviews import TrailReviewOperations
from db.createClient import get_supabase
from utils.cache import cache_control

try:
    from PIL import Image, ImageDraw
    PIL_AVAILABLE = True
except ImportError:
    PIL_AVAILABLE = False
    print("Warning: Pillow not installed, tile rendering will be unavailable")

import json

trails = Blueprint('trails', __name__, url_prefix='/trails')

# Server-side tile cache: avoids hitting the DB on every request.
# Key: (z, x, y) → (png_bytes, timestamp)
_TRAIL_TILE_CACHE: OrderedDict = OrderedDict()
_TRAIL_TILE_CACHE_MAX = 2000
_TRAIL_TILE_CACHE_TTL = 3600  # 1 hour

def _cache_trail_tile(key: tuple, png_bytes: bytes):
    if len(_TRAIL_TILE_CACHE) >= _TRAIL_TILE_CACHE_MAX:
        _TRAIL_TILE_CACHE.popitem(last=False)
    _TRAIL_TILE_CACHE[key] = (png_bytes, time.time())

def invalidate_trail_tile_cache():
    _TRAIL_TILE_CACHE.clear()
    _TRAIL_MVT_CACHE.clear()

@trails.route('/sync-bounds', methods=['GET', 'POST'])
# @requireSupabaseAuth
def sync_trails_in_bounds(explicit_bounds=None, min_trail_length_meters=0):
    data = None
    bounds = explicit_bounds

    if bounds is None:
        data = request.get_json(silent=True)
        bounds = data.get('bounds') if data else None
        min_trail_length_meters = data.get('min_trail_length_meters', min_trail_length_meters) if data else min_trail_length_meters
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
        osm_trails = OSMService.fetch_trails_in_bounds(bounds, min_trail_length_meters=min_trail_length_meters)

        if not osm_trails:
            return jsonify({
                "success": False,
                "message": "No trails found from OpenStreetMap in specified area"
            }), 404
    except Exception as e:
        logging.error(f"Error fetching trails from OSM: {e}")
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
        logging.error(f"Error inserting trails: {e}")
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
# @requireSupabaseAuth
def sync_norwegian_trails():
    """
    Backwards compatibility endpoint - syncs Oslo trails
    """

    NORWAY_BOUNDS = {
        "south": 59.80,
        "west": 10.55,
        "north": 60.05,
        "east": 11.05
    }

    OSLO_BBOX = {
        'south': 59.75,
        'west': 10.4,
        'north': 60.1,
        'east': 11.0
    }
    
    return sync_trails_in_bounds(OSLO_BBOX)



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
        logging.error(f"Error fetching trail {trail_id}: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching trail",
            "error": str(e)
        }), 500


@trails.route('/get-nearby-trail-names', methods=['GET'])
@requireSupabaseAuth
@cache_control(max_age=300)
def get_nearby_trail_names():
    """
    Get names of trails within a distance from a point
    Query parameters:
    - lng: longitude (required)
    - lat: latitude (required)  
    - distance: distance in meters (optional, default: 10000)
    """
    try:
        # Get required coordinates
        lng = request.args.get('long', type=float)
        lat = request.args.get('lat', type=float)
        
        if lng is None or lat is None:
            return jsonify({
                "success": False,
                "message": "lng and lat parameters are required"
            }), 400
        
        if lng==0.0 and lat==0.0:
            return jsonify({
                "success": False,
                "message": "lng and lat cannot be 0.0"
            }), 400

        print(f"Fetching trail names near [{lng}, {lat}]")
        
        # Get trail names within distance
        trail_names = TrailOperations.get_trail_names_within_distance(
            lng=lng, 
            lat=lat, 
            limit=50
        )
        
        return jsonify(trail_names), 200

    except Exception as e:
        logging.error(f"Error fetching nearby trail names at [{lng}, {lat}]: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching nearby trail names",
            "error": str(e)
        }), 500

@trails.route('/', methods=['POST'])
@requireSupabaseAuth
def create_trail():
    user_id = request.uid
    try:
        if request.content_type and 'multipart/form-data' in request.content_type:
            return create_trail_with_ride(user_id)
        data = request.get_json()
        for field in ['name', 'coordinates']:
            if not data.get(field):
                print(f"❌ Missing required field: {field}")
                return jsonify({
                    "success": False,
                    "message": f"Missing required field: {field}"
                }), 400

        coordinates = data['coordinates']
        if not isinstance(coordinates, list) or len(coordinates) < 2:
            print("❌ Invalid coordinates, must be at least two points")
            return jsonify({
                "success": False,
                "message": "Coordinates must be an array of at least 2 points"
            }), 400

        trail = TrailOperations.create_trail(
            name=data['name'],
            description=data.get('description', ''),
            style=data.get('style', 'unknown'),
            coordinates=coordinates,
            created_by=user_id
        )
        if not trail:
            return jsonify({
                "success": False,
                "message": "Failed to create trail"
            }), 500
        invalidate_trail_tile_cache()
        return jsonify({
            "success": True,
            "trail": trail,
            "message": "Trail created successfully"
        }), 201

    except Exception as e:
        logging.error(f"Error creating trail: {e}")
        return jsonify({
            "success": False,
            "message": "Error creating trail",
            "error": str(e)
        }), 500

from db.rides.uploadRides import uploadRide
from db.user.getUser import getUser
import json
def create_trail_with_ride(user_id):
    """
    Handle multipart form data with trail(s), ride, rideData, and images
    """
    try:
        trails_json_str = request.form.get("trails", "[]")
        ride_json_str = request.form.get("ride", "{}")
        ride_data_json_str = request.form.get("rideData", "[]")
        detected_trail_ids_str = request.form.get("detected_trail_ids", "[]")

        if not trails_json_str:
            print("❌ Missing trail data")
            return jsonify({"msg": "Missing trail data"}), 400
        if not ride_json_str:
            print("❌ Missing ride data")
            return jsonify({"msg": "Missing ride data"}), 400
        if not ride_data_json_str:
            print("❌ Missing ride data points")
            return jsonify({"msg": "Missing ride data points"}), 400

        try:
            trails_data = json.loads(trails_json_str)    
            ride = json.loads(ride_json_str)
            ride_data = json.loads(ride_data_json_str)
            detected_trail_ids = []
            detected_trail_ids = json.loads(detected_trail_ids_str)
        except json.JSONDecodeError as e:
            print(f"❌ JSON parsing error: {e}")
            return jsonify({"msg": "Invalid JSON data", "error": str(e)}), 400

        uploaded_files = request.files.getlist("files")
        created_trails = []
        created_trail_ids = []
        for trail_data in trails_data:
            if not trail_data.get('name'):
                print("❌ Missing trail name, skipping")
                continue
            if not trail_data.get('coordinates') or len(trail_data['coordinates']) < 2:
                print("❌ Trail coordinates must have at least 2 points, skipping")
                continue
            trail = TrailOperations.create_trail(
                name=trail_data['name'],
                description=trail_data.get('description', ''),
                style=trail_data.get('style', 'trail'),
                coordinates=trail_data['coordinates'], #[[lng, lat], [lng, lat], ...]
                created_by=user_id
            )
            if trail:
                created_trails.append(trail)
                created_trail_ids.append(trail.get('id'))
        if not created_trails:
            return jsonify({"msg": "Failed to create any valid trails"}), 500

        all_trail_ids = created_trail_ids + detected_trail_ids
        image_urls = uploadRide(user_id, ride, ride_data, uploaded_files, all_trail_ids)

        try:
            user = getUser(user_id)
        except Exception as e:
            logging.error(f"Failed to fetch user data for user {user_id}: {e}")
            return jsonify({"msg": "Trails and ride created but failed to fetch user data", "error": str(e)}), 500

        ride["imageUrls"] = image_urls
        return jsonify({
            "ride": ride,
            "ride_data": ride_data,
            "trails": created_trails,
            "total_likes": 0,
            "user": user,
            "comments": []
        }), 201

    except Exception as e:
        logging.error(f"Error creating trail with ride: {e}")
        import traceback
        traceback.print_exc()
        return jsonify({
            "msg": "Error creating trail with ride",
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
        logging.error(f"Error updating trail {trail_id}: {e}")
        return jsonify({
            "success": False,
            "message": "Error updating trail",
            "error": str(e)
        }), 500

@trails.route('/<trail_id>/review', methods=['POST'])
@requireSupabaseAuth
def submit_trail_review(trail_id):
    """
    Submit a review for a trail, including rating, difficulty vote, 
    updating latest title/description, and uploading images.
    
    Accepts multipart/form-data:
    - title (optional)
    - description (optional)
    - rating (optional, 1-5)
    - difficulty (optional)
    - files (optional array of images)
    """
    from time import time
    user_id = request.uid
    
    try:
        title = request.form.get("title")
        description = request.form.get("description")
        def to_int(val):
            if val is None or val == '':
                return None
            try:
                i = int(float(val))
                return i if i != 0 else None
            except (ValueError, TypeError):
                return None

        def to_bool(val):
            if val is None or val == '':
                return None
            return val.lower() == 'true'

        rating = to_int(request.form.get("rating"))
        difficulty = to_int(request.form.get("difficulty"))
        flowiness = to_int(request.form.get("flowiness"))
        roughness = to_int(request.form.get("roughness"))
        speedyness = to_int(request.form.get("speedyness"))
        has_jumps = to_bool(request.form.get("has_jumps"))
        crowdiness = to_int(request.form.get("crowdiness"))
        review = request.form.get("review")
        uploaded_files = request.files.getlist("files")
                
        # 1. Update title/description on trail if provided
        trail_updates = {}
        if title:
            trail_updates['name'] = title
        if description:
            trail_updates['description'] = description
            
        if trail_updates:
            TrailOperations.update_trail(trail_id, trail_updates)
            
        # 2. Add/update rating and difficulty
        if any(v is not None for v in [rating, difficulty, flowiness, roughness, speedyness, has_jumps, crowdiness, review]):
            TrailReviewOperations.add_or_update_review(trail_id, user_id, rating, difficulty, flowiness, roughness, speedyness, has_jumps, crowdiness, review)
            # Recalculate averages
            # TrailReviewOperations.update_trail_averages(trail_id)
            
        # 3. Upload images
        if uploaded_files:
            supabase = get_supabase()
            image_urls = []
            
            for file in uploaded_files:
                file_name = file.filename or f"trail_img_{int(time())}"
                storage_path = f"trails/{trail_id}/{user_id}/{file_name}"
                
                # Upload to Supabase Storage
                response = supabase.storage.from_("ride-images").upload(
                    path=storage_path,
                    file=file.read(),
                    file_options={"content-type": file.content_type or "image/jpeg"}
                )
                
                if response:
                    public_url = supabase.storage.from_("ride-images").get_public_url(storage_path)
                    image_urls.append(public_url)
                    
            if image_urls:
                TrailReviewOperations.add_images(trail_id, user_id, image_urls)
                TrailReviewOperations.update_trail_image_urls(trail_id)
                
        return jsonify({
            "success": True,
            "message": "Review submitted successfully"
        }), 201

    except Exception as e:
        logging.error(f"Error submitting trail review for {trail_id}: {e}")
        return jsonify({
            "success": False,
            "message": "Error submitting review",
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
        logging.error(f"Error deleting trail {trail_id}: {e}")
        return jsonify({
            "success": False,
            "message": "Error deleting trail",
            "error": str(e)
        }), 500


@trails.route('/nearby', methods=['GET'])
@requireSupabaseAuth  
@cache_control(max_age=300)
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

        #get the users that have ridden those trails
        try:
            rides_at_trails = RidesAtTrailsOperations.get_rides_for_trails([trail['id'] for trail in trails_data])
            print(f"found {len(trails_data)} trails near location")        
        except Exception as e:
            logging.error(f"Error fetching rides at trails: {e}")
            rides_at_trails = []
        return jsonify({
            "success": True,
            "trails": trails_data,
            "rides_at_trails": rides_at_trails,
            "count": len(trails_data),
            "search_center": {"lng": lng, "lat": lat},
            "search_radius_meters": distance
        }), 200

    except Exception as e:
        logging.error(f"Error fetching nearby trails at [{lng}, {lat}]: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching nearby trails",
            "error": str(e)
        }), 500

@trails.route('/bounds', methods=['GET'])
@requireSupabaseAuth
@cache_control(max_age=300)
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
        logging.error(f"Error fetching trails in bounds: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching trails in bounds",
            "error": str(e)
        }), 500
    

# @trails.route('/detect', methods=['POST'])
# @requireSupabaseAuth
# def detect_trails_for_ride():
#     """
#     Detect trails for a given ride's GPS coordinates
#     Expected JSON body:
#     {
#         "ride_coordinates": [[lng, lat], [lng, lat], ...],
#         "buffer_meters": 5000
#     }
#     """

#     data = request.get_json()
#     ride_coordinates = data.get('ride_coordinates') if data else None
#     buffer_meters = data.get('buffer_meters', 5000) if data else 5000

#     if not ride_coordinates or not isinstance(ride_coordinates, list) or len(ride_coordinates) < 1:
#         return jsonify({
#             "success": False,
#             "message": "ride_coordinates must be an array of at least 1 [lng, lat] points"
#         }), 400
    
#     if not isinstance(buffer_meters, int) or buffer_meters <= 0 or buffer_meters > 100000:
#         return jsonify({
#             "success": False,
#             "message": "buffer_meters must be a positive integer up to 100000"
#         }), 400
    
#     try:
#         detected_trails = TrailDetectionService.detect_trails_for_ride_with_bounds(
#             ride_coordinates=ride_coordinates,
#             buffer_meters=buffer_meters
#         )
        
#         return jsonify({
#             "success": True,
#             "detected_trails": detected_trails,
#             "count": len(detected_trails),
#             "buffer_meters": buffer_meters
#         }), 200
#     except Exception as e:
#         logging.error(f"Error detecting trails for ride: {e}")
#         return jsonify({
#             "success": False,
#             "message": "Error detecting trails for ride",
#             "error": str(e)
#         }), 500
    

@trails.route('/ridden-by-me', methods=['GET'])
@requireSupabaseAuth
def getTrailsIHaveRidden():
    """
    Get trails that the user has ridden
    Returns a list of trail objects
    """
    user_id = request.uid
    limit = int(request.args.get('limit', 100))

    try:
        trails = RidesAtTrailsOperations.getTrailsIHaveRidden(user_id, limit)
        return jsonify(trails), 200
    except Exception as e:
        logging.error(f"Error fetching trails ridden by user {user_id}: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching trails ridden by user",
            "error": str(e)
        }), 500
    
@trails.route('/get-all-trail-names', methods=['GET'])
@requireSupabaseAuth
@cache_control(max_age=3600)
def get_all_trail_names():
    """
    Get all trail names and their IDs
    Returns a list of {id, name} objects
    """

    lon = float(request.args.get('lon'))
    lat = float(request.args.get('lat'))

    try:
        trail_names = TrailOperations.getAllTrailIdsAndNames(lon, lat)
        print(f"✅ Returning {len(trail_names)} trail names")
        return jsonify(trail_names), 200
    except Exception as e:
        logging.error(f"Error fetching trail names: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching trail names",
            "error": str(e)
        }), 500


# ============================================================================
# TILE RENDERING ENDPOINTS
# ============================================================================

# Difficulty color mapping (RGB tuples)
DIFFICULTY_COLORS = {
    'easy': (76, 175, 80),       # Green
    'moderate': (255, 193, 7),   # Yellow/Amber
    'hard': (244, 67, 54),       # Red
    'expert': (139, 0, 0),     # Dark Red
    'unknown': (66, 133, 244),  # sky/Google-ish blue
}

def tile_to_lat_lng(z: int, x: int, y: int):
    """Convert tile coordinates to lat/lng bounding box"""
    n = 2.0 ** z
    lon_min = x / n * 360.0 - 180.0
    lon_max = (x + 1) / n * 360.0 - 180.0
    lat_max = math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * y / n))))
    lat_min = math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * (y + 1) / n))))
    return lat_min, lon_min, lat_max, lon_max

def lat_lng_to_tile_pixel(lat: float, lng: float, z: int, x: int, y: int, tile_size: int = 256):
    """Convert lat/lng to pixel coordinates within a tile"""
    lat_min, lon_min, lat_max, lon_max = tile_to_lat_lng(z, x, y)

    # Calculate pixel position
    px = (lng - lon_min) / (lon_max - lon_min) * tile_size
    py = (lat_max - lat) / (lat_max - lat_min) * tile_size

    return px, py

def parse_wkt_linestring(wkt: str):
    """Parse WKT LINESTRING to list of (lng, lat) tuples"""
    if not wkt or not wkt.startswith('LINESTRING'):
        return []

    # Extract coordinates from LINESTRING(lng lat, lng lat, ...)
    try:
        coords_str = wkt.replace('LINESTRING(', '').replace(')', '')
        coords = []
        for point in coords_str.split(','):
            parts = point.strip().split(' ')
            if len(parts) >= 2:
                lng, lat = float(parts[0]), float(parts[1])
                coords.append((lng, lat))
        return coords
    except Exception as e:
        import logging
        import traceback
        logging.error(f"[trails.py] Error details: {e}", exc_info=True)
        print(f"🔴 [trails.py] CRITICAL ERROR:")
        traceback.print_exc()
        print(f"Error parsing WKT: {e}")
        return []

@trails.route('/tiles/<int:z>/<int:x>/<int:y>.png', methods=['GET'])
def get_trail_tile(z, x, y):
    """
    Get a PNG tile with trail overlays rendered.
    Uses server-side rendering with Pillow.

    URL: /trails/tiles/{z}/{x}/{y}.png

    Returns:
        PNG image (256x256) with trails rendered
    """
    if not PIL_AVAILABLE:
        return jsonify({
            "success": False,
            "message": "Tile rendering unavailable - Pillow not installed"
        }), 503

    # Validate zoom level
    if z < 6 or z > 18:
        return jsonify({
            "success": False,
            "message": "Zoom level must be between 6 and 18"
        }), 400

    # Serve from cache if available (avoids DB hit + re-render)
    cache_key = (z, x, y)
    cached = _TRAIL_TILE_CACHE.get(cache_key)
    if cached:
        png_bytes, ts = cached
        if time.time() - ts < _TRAIL_TILE_CACHE_TTL:
            _TRAIL_TILE_CACHE.move_to_end(cache_key)
            resp = Response(png_bytes, mimetype='image/png')
            resp.headers['Cache-Control'] = 'public, max-age=3600'
            resp.headers['Access-Control-Allow-Origin'] = '*'
            return resp

    try:
        # Get trails intersecting this tile
        trails_data = TrailOperations.get_trails_in_tile(z, x, y)

        # Create transparent tile
        tile_size = 256
        img = Image.new('RGBA', (tile_size, tile_size), (0, 0, 0, 0))
        draw = ImageDraw.Draw(img)

        # Calculate line width based on zoom level
        if z <= 10:
            line_width = 2
        elif z <= 13:
            line_width = 3
        elif z <= 15:
            line_width = 4
        else:
            line_width = 5

        # Draw each trail
        if (len(trails_data) > 0):
            print("\n\n\ntile with trails: " + str((z, x, y)) + " has " + str(len(trails_data)) + " trails")
        for trail in trails_data:
            geom_wkt = trail.get('geom_wkt')
            if not geom_wkt:
                print(f"Trail {trail.get('id')} has no geometry")
                continue

            # Parse WKT geometry
            coords = parse_wkt_linestring(geom_wkt)
            if len(coords) < 2:
                print("trail has less than 2 coordinates")
                continue

            # Convert to pixel coordinates
            pixel_coords = []
            for lng, lat in coords:
                px, py = lat_lng_to_tile_pixel(lat, lng, z, x, y, tile_size)
                pixel_coords.append((px, py))

            # Get color based on difficulty
            difficulty = trail.get('difficulty', 'unknown')
            color_rgb = DIFFICULTY_COLORS.get(difficulty, DIFFICULTY_COLORS['unknown'])
            color_rgba = color_rgb + (160,)  # Add alpha (semi-transparent for layer visibility)

            # Draw the trail line
            if len(pixel_coords) >= 2:
                draw.line(pixel_coords, fill=color_rgba, width=line_width, joint='curve')

        # Save to bytes
        img_bytes = io.BytesIO()
        img.save(img_bytes, format='PNG', optimize=True)
        png_bytes = img_bytes.getvalue()
        _cache_trail_tile(cache_key, png_bytes)

        # Return with cache headers
        response = Response(png_bytes, mimetype='image/png')
        response.headers['Cache-Control'] = 'public, max-age=3600'  # 1 hour cache
        response.headers['Access-Control-Allow-Origin'] = '*'
        return response

    except Exception as e:
        logging.error(f"Error generating tile z={z}, x={x}, y={y}: {e}")
        # Return empty transparent tile on error
        img = Image.new('RGBA', (256, 256), (0, 0, 0, 0))
        img_bytes = io.BytesIO()
        img.save(img_bytes, format='PNG')
        img_bytes.seek(0)
        return Response(img_bytes.getvalue(), mimetype='image/png')


# ============================================================================
# MVT (VECTOR TILE) ENDPOINTS
# ============================================================================

from db.mvt_db import query_mvt

_TRAIL_MVT_CACHE: OrderedDict = OrderedDict()
_TRAIL_MVT_CACHE_MAX = 2000
_TRAIL_MVT_CACHE_TTL = 3600

def _cache_trail_mvt(key: tuple, pbf_bytes: bytes):
    if len(_TRAIL_MVT_CACHE) >= _TRAIL_MVT_CACHE_MAX:
        _TRAIL_MVT_CACHE.popitem(last=False)
    _TRAIL_MVT_CACHE[key] = (pbf_bytes, time.time())


def invalidate_trail_mvt_cache():
    _TRAIL_MVT_CACHE.clear()


_TRAIL_MVT_SQL = """
SELECT ST_AsMVT(q, 'trails', 4096, 'geom_mvt')
FROM (
  SELECT
    id::text,
    name,
    style,
    CASE
      WHEN average_difficulty IS NULL THEN 'unknown'
      WHEN average_difficulty < 2.5   THEN 'easy'
      WHEN average_difficulty < 5.0   THEN 'moderate'
      WHEN average_difficulty < 7.5   THEN 'hard'
      ELSE                                 'expert'
    END AS difficulty,
    ST_AsMVTGeom(
      ST_Transform(
        CASE WHEN %s <= 11 THEN geom_z10 WHEN %s <= 14 THEN geom_z14 ELSE geom END,
        3857
      ),
      ST_TileEnvelope(%s, %s, %s),
      4096, 64, true
    ) AS geom_mvt
  FROM trails
  WHERE geom IS NOT NULL
    AND ST_Intersects(geom, ST_Transform(ST_TileEnvelope(%s, %s, %s), 4326))
) q
WHERE geom_mvt IS NOT NULL
"""

_EMPTY_PBF = b''

@trails.route('/tiles/<int:z>/<int:x>/<int:y>.pbf', methods=['GET'])
def get_trail_tile_mvt(z, x, y):
    if z < 6 or z > 18:
        return Response(_EMPTY_PBF, mimetype='application/x-protobuf')

    cache_key = ('mvt', z, x, y)
    cached = _TRAIL_MVT_CACHE.get(cache_key)
    if cached:
        pbf_bytes, ts = cached
        if time.time() - ts < _TRAIL_MVT_CACHE_TTL:
            _TRAIL_MVT_CACHE.move_to_end(cache_key)
            resp = Response(pbf_bytes, mimetype='application/x-protobuf')
            resp.headers['Cache-Control'] = 'public, max-age=3600'
            resp.headers['Access-Control-Allow-Origin'] = '*'
            return resp

    try:
        params = (z, z, z, x, y, z, x, y)
        pbf_bytes = query_mvt(_TRAIL_MVT_SQL, params) or _EMPTY_PBF
        _cache_trail_mvt(cache_key, pbf_bytes)
        resp = Response(pbf_bytes, mimetype='application/x-protobuf')
        resp.headers['Cache-Control'] = 'public, max-age=3600'
        resp.headers['Access-Control-Allow-Origin'] = '*'
        return resp
    except Exception as e:
        logging.error(f"Error generating trail MVT tile z={z}, x={x}, y={y}: {e}")
        return Response(_EMPTY_PBF, mimetype='application/x-protobuf')


@trails.route('/at-point', methods=['GET'])
@requireSupabaseAuth
def get_trail_at_point():
    """
    Get the nearest trail to a point (for tap selection on map).

    Query parameters:
    - lat: latitude (required)
    - lng: longitude (required)
    - tolerance: search radius in meters (optional, default: 50)

    Returns:
        Trail data if found within tolerance, or 404 if no trail nearby
    """
    try:
        lat = request.args.get('lat', type=float)
        lng = request.args.get('lng', type=float)
        tolerance = request.args.get('tolerance', 50.0, type=float)

        if lat is None or lng is None:
            return jsonify({
                "success": False,
                "message": "lat and lng parameters are required"
            }), 400

        # Validate tolerance
        if tolerance <= 0 or tolerance > 1000:
            return jsonify({
                "success": False,
                "message": "tolerance must be between 1 and 1000 meters"
            }), 400

        # Get nearest trail
        trail = TrailOperations.get_trail_at_point(lat, lng, tolerance)

        if not trail:
            return jsonify({
                "success": False,
                "message": "No trail found within tolerance"
            }), 404

        # Fetch ride statistics for this trail
        trail_id = str(trail.get('id'))
        try:
            supabase = get_supabase()

            # Get rides at this trail with user info
            rides_result = supabase.table('rides_at_trails') \
                .select('ride_id, ride(user_id)') \
                .eq('trail_id', trail_id) \
                .execute()

            rides_data = rides_result.data if rides_result.data else []

            # Count total rides and unique riders
            total_rides = len(rides_data)
            unique_riders = set()
            for ride_record in rides_data:
                if ride_record.get('ride') and ride_record['ride'].get('user_id'):
                    unique_riders.add(ride_record['ride']['user_id'])

            # Add to trail data
            trail['ridden_by'] = list(unique_riders)
            trail['ride_count'] = total_rides

        except Exception as stats_error:
            import logging
            import traceback
            logging.error(f"[trails.py] Error details: {stats_error}", exc_info=True)
            print(f"🔴 [trails.py] CRITICAL ERROR:")
            traceback.print_exc()
            logging.warning(f"Could not fetch ride stats for trail {trail_id}: {stats_error}")
            # Default to empty if stats fetch fails
            trail['ridden_by'] = []
            trail['rides_at_trail'] = []

        return jsonify({
            "success": True,
            "trail": trail
        }), 200

    except Exception as e:
        logging.error(f"Error getting trail at point lat={lat}, lng={lng}: {e}")
        return jsonify({
            "success": False,
            "message": "Error finding trail at point",
            "error": str(e)
        }), 500