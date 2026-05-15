from flask import request, jsonify, Blueprint, Response
import logging
import math
from time import time
import traceback
import time
from collections import OrderedDict
from auth.requireSupabaseAuth import requireSupabaseAuth
from serverRoutes import user
from services.osmService import OSMService
from services.trailDetectionService import TrailDetectionService
from db.database import db
from db.trails.ridesAtTrails import get_rides_for_trails, get_trails_ridden_by_user
from db.trails.trailOperations import (
    create_trail as db_create_trail,
    delete_trail as db_delete_trail,
    get_all_trail_names_with_best_times,
    get_trail_at_point as db_get_trail_at_point,
    get_trail_by_id as db_get_trail_by_id,
    get_trail_names_within_distance,
    get_trails_in_bounds as db_get_trails_in_bounds,
    get_trails_within_distance as db_get_trails_within_distance,
    insert_trails as db_insert_trails,
    update_trail as db_update_trail,
)
from db.trails.trailReviews import add_images, add_or_update_review
from db.database import Database
from db.rides.uploadRides import uploadRide
from db.user.getUser import getUser
from db.user.schema import UserSchema
from db.database import db
from db.createClient import get_supabase
from utils.cache import cache_control

trails = Blueprint('trails', __name__, url_prefix='/trails')


@trails.route('/sync-bounds', methods=['GET', 'POST'])
@requireSupabaseAuth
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
        
    try:
        result = db_insert_trails(db.session, osm_trails)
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


@trails.route('/<trail_id>', methods=['GET'])
@requireSupabaseAuth
def get_trail(trail_id):
    try:
        trail = db_get_trail_by_id(db.session, trail_id)
        if not trail:
            return jsonify({
                "success": False,
                "message": "Trail not found"
            }), 404
        return jsonify({
            "success": True,
            "trail": trail.model_dump(mode='json')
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
    try:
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
        trail_names = get_trail_names_within_distance(db.session, lng=lng, lat=lat, limit=50)
        return jsonify([t.model_dump(mode='json') for t in trail_names]), 200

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
        data = request.get_json(silent=True)
        if data and 'trails' in data:
            return _create_trail_with_ride(user_id)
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

        trail = db_create_trail(
            db.session,
            name=data['name'],
            description=data.get('description', ''),
            style=data.get('style', 'unknown'),
            coordinates=coordinates,
            created_by=user_id,
        )
        return jsonify({
            "success": True,
            "trail": trail.model_dump(mode='json'),
            "message": "Trail created successfully"
        }), 201

    except Exception as e:
        logging.error(f"Error creating trail: {e}")
        return jsonify({
            "success": False,
            "message": "Error creating trail",
            "error": str(e)
        }), 500


def _create_trail_with_ride(user_id):
    data = request.get_json()
    if not data:
        return jsonify({"msg": "Missing JSON body"}), 400
    trails_data        = data.get("trails", [])
    ride               = data.get("ride", {})
    ride_data          = data.get("rideData", [])
    detected_trail_ids = data.get("detectedTrailIds", [])
    image_urls         = data.get("imageUrls", [])
    if not trails_data:
        return jsonify({"msg": "Missing trail data"}), 400
    if not ride:
        return jsonify({"msg": "Missing ride data"}), 400
    if not ride_data:
        return jsonify({"msg": "Missing ride data points"}), 400
    created_trails = []
    created_trail_ids = []
    try:
        for trail_data in trails_data:
            if not trail_data.get('name'):
                print("❌ Missing trail name, skipping")
                continue
            if not trail_data.get('coordinates') or len(trail_data['coordinates']) < 2:
                print("❌ Trail coordinates must have at least 2 points, skipping")
                continue
            trail = db_create_trail(
                db.session,
                name=trail_data['name'],
                description=trail_data.get('description', ''),
                style=trail_data.get('style', 'trail'),
                coordinates=trail_data['coordinates'],
                created_by=user_id,
            )
            if trail:
                created_trails.append(trail)
                created_trail_ids.append(str(trail.id))
        if not created_trails:
            return jsonify({"msg": "Failed to create any valid trails"}), 500
        all_trail_ids = created_trail_ids + detected_trail_ids
        uploadRide(user_id, ride, ride_data, image_urls, all_trail_ids) #TODO: Use sqalchmey
        try:
            user :UserSchema = getUser(db.session, user_id)
        except Exception as e:
            logging.error(f"Failed to fetch user data for user {user_id}: {e}")
            return jsonify({"msg": "Trails and ride created but failed to fetch user data", "error": str(e)}), 500
        ride["imageUrls"] = image_urls
        return jsonify({
            "ride": ride,
            "ride_data": ride_data,
            "trails": [t.model_dump(mode='json') for t in created_trails],
            "total_likes": 0,
            "user": user.model_dump(mode='json') if user else None,
            "comments": []
        }), 201
    except Exception as e:
        logging.error(f"Error creating trail with ride: {e}")
        traceback.print_exc()
        return jsonify({
            "msg": "Error creating trail with ride",
            "error": str(e)
        }), 500

@trails.route('/<trail_id>', methods=['PUT'])
@requireSupabaseAuth
def update_trail(trail_id):
    data = request.get_json()
    if 'coordinates' in data:
        coordinates = data['coordinates']
        if not isinstance(coordinates, list) or len(coordinates) < 2:
            return jsonify({
                "success": False,
                "message": "Coordinates must be an array of at least 2 points"
            }), 400
    try:
        trail = db_update_trail(db.session, trail_id, data)
        if not trail:
            return jsonify({
                "success": False,
                "message": "Trail not found or update failed"
            }), 404
        return jsonify({
            "success": True,
            "trail": trail.model_dump(mode='json'),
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
    user_id = request.uid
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
    try:
        if trail_updates:
            db_update_trail(db.session, trail_id, trail_updates)
    except Exception as e:
        logging.error(f"Error updating trail info for review: {e}")
        return jsonify({"success": False, "message": "Error updating trail info", "error": str(e)}), 500
    

    # 2. Add/update rating and difficulty
    if any(v is not None for v in [rating, difficulty, flowiness, roughness, speedyness, has_jumps, crowdiness, review]):
        add_or_update_review(db.session, trail_id, user_id, rating, difficulty, flowiness, roughness, speedyness, has_jumps, crowdiness, review)
        # Recalculate averages
        # TrailReviewOperations.update_trail_averages(trail_id) #TODO: Look into if we still need this
        
    # 3. Upload images
    if uploaded_files:
        supabase = get_supabase()
        image_urls = []
    
    try:
        for file in uploaded_files:
            file_name = file.filename or f"trail_img_{int(time())}"
            storage_path = f"trails/{trail_id}/{user_id}/{file_name}"
            response = supabase.storage.from_("ride-images").upload(
                path=storage_path,
                file=file.read(),
                file_options={"content-type": file.content_type or "image/jpeg"}
            )
            if response:
                public_url = supabase.storage.from_("ride-images").get_public_url(storage_path)
                image_urls.append(public_url)   
        if image_urls:
            add_images(db.session, trail_id, user_id, image_urls)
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
    try:
        success = db_delete_trail(db.session, trail_id)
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
    try:
        lng = request.args.get('lng', type=float)
        lat = request.args.get('lat', type=float)
        if lng is None or lat is None:
            return jsonify({
                "success": False,
                "message": "lng and lat parameters are required"
            }), 400
        distance = int(request.args.get('distance', 10000))
        difficulty = request.args.get('difficulty')
        style = request.args.get('style')
        if distance <= 0 or distance > 100000:  # max 100km
            return jsonify({
                "success": False,
                "message": "distance must be between 1 and 100000 meters"
            }), 400
        trails_data = db_get_trails_within_distance(
            db.session, lng=lng, lat=lat, distance_meters=distance,
            difficulty=difficulty, style=style,
        )
        try:
            rides_at_trails = get_rides_for_trails(db.session, [str(t.id) for t in trails_data])
        except Exception as e:
            logging.error(f"Error fetching rides at trails: {e}")
            rides_at_trails = []
        return jsonify({
            "success": True,
            "trails": [t.model_dump(mode='json') for t in trails_data],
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
    

@trails.route('/ridden-by-me', methods=['GET'])
@requireSupabaseAuth
def getTrailsIHaveRidden():
    user_id = request.uid
    limit = int(request.args.get('limit', 100))
    try:
        trails = get_trails_ridden_by_user(db.session, user_id, limit)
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
    lon = float(request.args.get('lon'))
    lat = float(request.args.get('lat'))
    try:
        trail_names = get_all_trail_names_with_best_times(db.session, lon, lat)
        return jsonify([t.model_dump(mode='json') for t in trail_names]), 200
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
        with _db.Session() as session:
            trail = db_get_trail_at_point(session, lat, lng, tolerance)

        if not trail:
            return jsonify({
                "success": False,
                "message": "No trail found within tolerance"
            }), 404

        # Fetch ride statistics for this trail
        trail_id = str(trail.id)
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
            trail.ridden_by = list(unique_riders)
            trail.ride_count = total_rides

        except Exception as stats_error:
            logging.warning(f"Could not fetch ride stats for trail {trail_id}: {stats_error}")
            trail.ridden_by = []

        return jsonify({
            "success": True,
            "trail": trail.model_dump(mode='json')
        }), 200

    except Exception as e:
        logging.error(f"Error getting trail at point lat={lat}, lng={lng}: {e}")
        return jsonify({
            "success": False,
            "message": "Error finding trail at point",
            "error": str(e)
        }), 500