from flask import request, jsonify, Blueprint, Response
import logging
import math
import io
import time
from collections import OrderedDict
import numpy as np
from auth.requireSupabaseAuth import requireSupabaseAuth

from db.rides.getRides import getMyRides
from services.trailDetectionService import TrailDetectionService
from db.rides.rideOperations import RideOperations
from utils.cache import cache_control

# Server-side tile cache: avoids hitting the DB on every request.
# Key: (z, x, y) → (png_bytes, timestamp)
_RIDE_TILE_CACHE: OrderedDict = OrderedDict()
_RIDE_TILE_CACHE_MAX = 2000
_RIDE_TILE_CACHE_TTL = 3600  # 1 hour

def _cache_ride_tile(key: tuple, png_bytes: bytes):
    if len(_RIDE_TILE_CACHE) >= _RIDE_TILE_CACHE_MAX:
        _RIDE_TILE_CACHE.popitem(last=False)
    _RIDE_TILE_CACHE[key] = (png_bytes, time.time())

def invalidate_ride_tile_cache():
    _RIDE_TILE_CACHE.clear()
    _RIDE_MVT_CACHE.clear()

try:
    from PIL import Image, ImageDraw, ImageFilter
    PIL_AVAILABLE = True
except ImportError:
    PIL_AVAILABLE = False
    print("\n\n\nERROR, Pillow library not available. Tile rendering will be disabled. Install with 'pip install Pillow' to enable\n\n\n")

ride = Blueprint('ride', __name__, url_prefix='/ride')

# Ride color for tile rendering (blue - distinct from trail difficulty colors)
RIDE_COLOR = (66, 133, 244)

@ride.route('/my-rides', methods=['GET'])
@requireSupabaseAuth
def getMyRidesRoute():
    userId = request.uid

    print(f"---GET MY RIDES FOR USER {userId}---")
    
    if not userId:
        return jsonify({"msg": "Missing userId"}), 400
    
    try:
        # Assuming you have a function to get rides for a user
        rides = getMyRides(userId)

        return jsonify(rides), 200 #allow to send an empty list if no rides found
    except Exception as e:
        logging.error(f"Error retrieving rides for user {userId}: {e}")
        return jsonify({"msg": "Error retrieving rides", "error": str(e)}), 500
    

from db.rides.getRides import getAllRidesEver
@ride.route('/all-rides', methods=['GET'])
@requireSupabaseAuth
def getAllRidesRoute():    
    try:
        rides = getAllRidesEver()
        return jsonify(rides), 200  # allow to send an empty list if no rides found
    except Exception as e:
        logging.error(f"Error retrieving all rides: {e}")
        return jsonify({"msg": "Error retrieving all rides", "error": str(e)}), 500
    

from db.rides.uploadRides import uploadRide
from db.trails.trailOperations import TrailOperations
from datetime import datetime
from db.user.getUser import getUser
import json
@ride.route('/sync', methods=['POST'])
@requireSupabaseAuth
def syncRidesRoute():
    userId = request.uid
    print(f"---SYNC RIDES FOR USER {userId}---")

    if not userId:
        print("missing user id")
        return jsonify({"msg": "Missing userId"}), 400

    try:
        # Extract individual form fields (NEW FORMAT)
        ride_json_str = request.form.get("ride")
        ride_data_json_str = request.form.get("rideData")
        dont_ask_to_upload_new_trail = request.form.get("dontAskToUploadNewTrail", "false").lower() == "true"
        

        # Validate required fields
        if not ride_json_str:
            print("❌ Missing ride data")
            return jsonify({"msg": "Missing ride data"}), 400
            
        if not ride_data_json_str:
            print("❌ Missing ride data")
            return jsonify({"msg": "Missing ride data"}), 400

        # Parse JSON strings
        try:
            ride = json.loads(ride_json_str)
            ride_data = json.loads(ride_data_json_str)
        except json.JSONDecodeError as e:
            print(f"❌ JSON parsing error: {e}")
            return jsonify({"msg": "Invalid JSON data", "error": str(e)}), 400

        # Extract files
        uploaded_files = request.files.getlist("files")  # list of FileStorage objects
        print(f"Uploaded files: {uploaded_files}")
      
        # Group coordinates by lap
        laps_coordinates = {}
        for rd in ride_data:
            lng = rd.get("longitude")
            lat = rd.get("latitude")
            lap = rd.get("lap", 1)
            if lap is None:
                lap = 1
                
            if lng is not None and lat is not None:
                if lap not in laps_coordinates:
                    laps_coordinates[lap] = []
                laps_coordinates[lap].append([lng, lat])

        unmapped_laps = []
        all_detected_trails = []
        for lap, coords in laps_coordinates.items():
            if len(coords) < 2:
                continue
            trails = TrailDetectionService.detect_trails_for_ride(coords)
            if len(trails) > 0:
                all_detected_trails.extend(trails)
            else:
                unmapped_laps.append({
                    "lap": lap,
                    "coordinates": coords
                })
        trail_ids = [trail["trail"]["id"] for trail in all_detected_trails]
        
        if len(unmapped_laps) > 0 and not dont_ask_to_upload_new_trail:
            return jsonify({
                "message": "Some laps are in uncharted territory, please specify new trails",
                "unmapped_laps": unmapped_laps,
                "detected_trail_ids": trail_ids
            }), 300
        
        image_urls = uploadRide(userId, ride, ride_data, uploaded_files, trail_ids)
        invalidate_ride_tile_cache()  # new ride means tiles need re-rendering

        try:
            user = getUser(userId)
        except Exception as e:
            logging.error(f"Failed to fetch user data for userId {userId}: {e}")
            return jsonify({"msg": "Ride uploaded but failed to fetch user data", "error": str(e)}), 500
        
        from services.notificationService import notify_new_ride
        notify_new_ride(userId, ride.get("id") if isinstance(ride, dict) else None)

        # Add uploaded image URLs to the ride dict using the key the Swift client expects
        ride["imageUrls"] = image_urls

        return jsonify({
            "ride": ride,
            "ride_data": ride_data,
            "trails": [trail["trail"] for trail in all_detected_trails],
            "total_likes": 0,
            "user": user,
            "comments": []
        }), 200
            
    except Exception as e:
        logging.error(f"Error syncing rides for user {userId}: {e}")
        return jsonify({"msg": "Error syncing rides", "error": str(e)}), 500
    


from db.rides.getRides import get_public_rides_within_distance, get_rides_for_heatmap


@ride.route('/heatmap', methods=['GET'])
@requireSupabaseAuth
@cache_control(max_age=3600)
def get_heatmap_data():
    """
    Combined endpoint for heatmap visualization.
    Returns both lightweight ride coordinates AND trails in a single request.

    Query parameters:
    - lng: longitude (required)
    - lat: latitude (required)
    - distance: distance in meters (optional, default: 10000)
    - limit: max rides to return (optional, default: 50)
    """
    try:
        lng = request.args.get('lng', type=float)
        lat = request.args.get('lat', type=float)

        if lng is None or lat is None:
            return jsonify({
                "success": False,
                "message": "lng and lat parameters are required"
            }), 400

        distance = int(request.args.get('distance', 10000))
        limit = int(request.args.get('limit', 50))

        # Validate parameters
        if distance <= 0 or distance > 100000:
            return jsonify({
                "success": False,
                "message": "distance must be between 1 and 100000 meters"
            }), 400

        if limit <= 0 or limit > 100:
            return jsonify({
                "success": False,
                "message": "limit must be between 1 and 100"
            }), 400

        print(f"Fetching heatmap data near [{lng}, {lat}] within {distance}m, limit {limit}")

        # Get lightweight ride data
        rides = get_rides_for_heatmap(lng, lat, distance, limit)

        # Get trails in the same area
        trails_data = TrailOperations.get_trails_within_distance(
            lng=lng,
            lat=lat,
            distance_meters=distance
        )

        # Return only needed fields for map display
        trails = [{
            'id': trail['id'],
            'name': trail['name'],
            'description': trail.get('description', ''),
            'difficulty': trail.get('difficulty', 'unknown'),
            'style': trail.get('style', 'unknown'),
            'coordinates': trail.get('coordinates', []),
            'ridden_by': trail.get('ridden_by', []),
            'created_at': trail.get('created_at', ''),
            'created_by': trail.get('created_by', ''),
            'distance_from_start': trail.get('distance_from_start', 0)
        } for trail in trails_data]

        print(f"Returning {len(rides)} rides and {len(trails)} trails for heatmap")
        return jsonify({
            "success": True,
            "rides": rides,
            "trails": trails,
            "search_center": {"lng": lng, "lat": lat},
            "search_radius_meters": distance
        }), 200

    except Exception as e:
        logging.error(f"Error fetching heatmap data at [{lng}, {lat}]: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching heatmap data",
            "error": str(e)
        }), 500


@ride.route('/nearby', methods=['GET'])
@requireSupabaseAuth  
@cache_control(max_age=300)
def get_nearby_rides():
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

        print(f"Fetching rides near [{lng}, {lat}] within {distance}m")

        # Validate distance
        if distance <= 0 or distance > 100000:  # max 100km
            return jsonify({
                "success": False,
                "message": "distance must be between 1 and 100000 meters"
            }), 400
        
        # Get rides within distance
        rides = get_public_rides_within_distance(lng, lat, distance)

        print(f"found {len(rides)} rides near location")
        
        return jsonify({
            "success": True,
            "rides": rides,
            "search_center": {"lng": lng, "lat": lat},
            "search_radius_meters": distance
        }), 200
        
    except Exception as e:
        logging.error(f"Error fetching nearby rides at [{lng}, {lat}]: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching nearby trails",
            "error": str(e)
        }), 500


# ============================================================================
# TILE RENDERING ENDPOINTS
# ============================================================================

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
    px = (lng - lon_min) / (lon_max - lon_min) * tile_size
    py = (lat_max - lat) / (lat_max - lat_min) * tile_size
    return px, py


def parse_wkt_linestring(wkt: str):
    """Parse WKT LINESTRING to list of (lng, lat) tuples"""
    if not wkt or not wkt.startswith('LINESTRING'):
        return []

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
        logging.error(f"[rides.py] Error details: {e}", exc_info=True)
        print(f"🔴 [rides.py] CRITICAL ERROR:")
        traceback.print_exc()
        print(f"Error parsing WKT: {e}")
        return []

_LUT_SIZE = 1024
_DENSITY_SCALE = 0.5  # higher = colors saturate with fewer overlapping rides

def _build_thermal_lut() -> np.ndarray:
    stops_t = [0.0,  0.05, 0.30, 0.55, 0.75, 1.0]
    stops_r = [0,    0,    0,    80,   255,  255]
    stops_g = [0,    50,   200,  255,  220,   40]
    stops_b = [0,    255,  255,   80,    0,   40]
    stops_a = [0,    150,  200,  220,  240,  255]
    t = np.linspace(0.0, 1.0, _LUT_SIZE)
    lut = np.zeros((_LUT_SIZE, 4), dtype=np.uint8)
    for ch, stops in enumerate([stops_r, stops_g, stops_b, stops_a]):
        lut[:, ch] = np.clip(np.interp(t, stops_t, stops), 0, 255).astype(np.uint8)
    return lut

_THERMAL_LUT = _build_thermal_lut()



@ride.route('/tiles/<int:z>/<int:x>/<int:y>.png', methods=['GET'])
def get_ride_tile(z, x, y):
    if not PIL_AVAILABLE:
        return jsonify({"success": False, "message": "Tile rendering unavailable - Pillow not installed"}), 503

    if z < 6 or z > 18:
        return jsonify({"success": False, "message": "Zoom level must be between 8 and 18"}), 400

    # Serve from cache if available (avoids DB hit + re-render)
    cache_key = (z, x, y)
    cached = _RIDE_TILE_CACHE.get(cache_key)
    if cached:
        png_bytes, ts = cached
        if time.time() - ts < _RIDE_TILE_CACHE_TTL:
            _RIDE_TILE_CACHE.move_to_end(cache_key)
            resp = Response(png_bytes, mimetype='image/png')
            resp.headers['Cache-Control'] = 'public, max-age=3600'
            resp.headers['Access-Control-Allow-Origin'] = '*'
            return resp

    try:
        rides_data = RideOperations.get_rides_in_tile(z, x, y)

        tile_size = 256

        # 1px wider than trail lines (2/3/4/5), minimal blur for edge softness only
        if z <= 10:
            glow_width = 3
            blur_radius = 1
        elif z <= 13:
            glow_width = 4
            blur_radius = 1
        elif z <= 15:
            glow_width = 5
            blur_radius = 1
        else:
            glow_width = 6
            blur_radius = 1

        # Float density accumulation — values exceed 1.0 where rides overlap
        density = np.zeros((tile_size, tile_size), dtype=np.float32)

        for ride_record in rides_data:
            geom_wkt = ride_record.get('geom_wkt')
            if not geom_wkt:
                continue

            coords = parse_wkt_linestring(geom_wkt)
            if len(coords) < 2:
                continue

            pixel_coords = [
                lat_lng_to_tile_pixel(lat, lng, z, x, y, tile_size)
                for lng, lat in coords
            ]

            tmp = Image.new('L', (tile_size, tile_size), 0)
            ImageDraw.Draw(tmp).line(pixel_coords, fill=255, width=glow_width, joint='curve')
            tmp = tmp.filter(ImageFilter.GaussianBlur(radius=blur_radius))
            density += np.asarray(tmp, dtype=np.float32) / 255.0

        # If no data, return transparent tile
        if density.max() == 0:
            img = Image.new('RGBA', (tile_size, tile_size), (0, 0, 0, 0))
            img_bytes = io.BytesIO()
            img.save(img_bytes, format='PNG', optimize=True)
            png_bytes = img_bytes.getvalue()
            _cache_ride_tile(cache_key, png_bytes)
            response = Response(png_bytes, mimetype='image/png')
            response.headers['Cache-Control'] = 'public, max-age=3600'
            response.headers['Access-Control-Allow-Origin'] = '*'
            return response

        # Smooth normalization: 1 − exp(−k·d) maps [0, ∞) → [0, 1) continuously
        t = 1.0 - np.exp(-density * _DENSITY_SCALE)

        # LUT lookup — map each pixel's t value to RGBA via thermal gradient
        lut_idx = np.clip((t * (_LUT_SIZE - 1)).astype(np.int32), 0, _LUT_SIZE - 1)
        rgba_array = np.zeros((tile_size, tile_size, 4), dtype=np.uint8)
        for ch in range(4):
            rgba_array[:, :, ch] = _THERMAL_LUT[lut_idx, ch]

        rgba = Image.fromarray(rgba_array, 'RGBA')

        img_bytes = io.BytesIO()
        rgba.save(img_bytes, format='PNG', optimize=True)
        png_bytes = img_bytes.getvalue()
        _cache_ride_tile(cache_key, png_bytes)

        response = Response(png_bytes, mimetype='image/png')
        response.headers['Cache-Control'] = 'public, max-age=3600'
        response.headers['Access-Control-Allow-Origin'] = '*'
        return response

    except Exception as e:
        logging.error(f"Error generating ride tile z={z}, x={x}, y={y}: {e}")
        # Return transparent tile on error
        img = Image.new('RGBA', (256, 256), (0, 0, 0, 0))
        img_bytes = io.BytesIO()
        img.save(img_bytes, format='PNG')
        img_bytes.seek(0)
        return Response(img_bytes.getvalue(), mimetype='image/png')


# ============================================================================
# MVT (VECTOR TILE) ENDPOINTS
# ============================================================================

from db.mvt_db import query_mvt

_RIDE_MVT_CACHE: OrderedDict = OrderedDict()
_RIDE_MVT_CACHE_MAX = 2000
_RIDE_MVT_CACHE_TTL = 3600

def _cache_ride_mvt(key: tuple, pbf_bytes: bytes):
    if len(_RIDE_MVT_CACHE) >= _RIDE_MVT_CACHE_MAX:
        _RIDE_MVT_CACHE.popitem(last=False)
    _RIDE_MVT_CACHE[key] = (pbf_bytes, time.time())


_RIDE_MVT_SQL = """
SELECT ST_AsMVT(q, 'rides', 4096, 'geom_mvt')
FROM (
  SELECT
    ST_AsMVTGeom(
      ST_Transform(
        CASE
          WHEN %s <= 11 THEN COALESCE(geom_z10, geom)
          WHEN %s <= 14 THEN COALESCE(geom_z14, geom)
          ELSE geom
        END,
        3857
      ),
      ST_TileEnvelope(%s, %s, %s),
      4096, 64, true
    ) AS geom_mvt
  FROM ride
  WHERE is_public = true
    AND geom IS NOT NULL
    AND ST_Intersects(geom, ST_Transform(ST_TileEnvelope(%s, %s, %s), 4326))
) q
WHERE geom_mvt IS NOT NULL
"""

_EMPTY_PBF = b''

@ride.route('/tiles/<int:z>/<int:x>/<int:y>.pbf', methods=['GET'])
def get_ride_tile_mvt(z, x, y):
    if z < 6 or z > 18:
        return Response(_EMPTY_PBF, mimetype='application/x-protobuf')

    cache_key = ('mvt', z, x, y)
    cached = _RIDE_MVT_CACHE.get(cache_key)
    if cached:
        pbf_bytes, ts = cached
        if time.time() - ts < _RIDE_MVT_CACHE_TTL:
            _RIDE_MVT_CACHE.move_to_end(cache_key)
            resp = Response(pbf_bytes, mimetype='application/x-protobuf')
            resp.headers['Cache-Control'] = 'public, max-age=3600'
            resp.headers['Access-Control-Allow-Origin'] = '*'
            return resp

    try:
        params = (z, z, z, x, y, z, x, y)
        pbf_bytes = query_mvt(_RIDE_MVT_SQL, params) or _EMPTY_PBF
        _cache_ride_mvt(cache_key, pbf_bytes)
        resp = Response(pbf_bytes, mimetype='application/x-protobuf')
        resp.headers['Cache-Control'] = 'public, max-age=3600'
        resp.headers['Access-Control-Allow-Origin'] = '*'
        return resp
    except Exception as e:
        logging.error(f"Error generating ride MVT tile z={z}, x={x}, y={y}: {e}")
        return Response(_EMPTY_PBF, mimetype='application/x-protobuf')