from flask import request, jsonify, Blueprint, Response
import logging
import math
import io
from auth.requireSupabaseAuth import requireSupabaseAuth

from db.rides.getRides import getMyRides
from services.trailDetectionService import TrailDetectionService
from db.rides.rideOperations import RideOperations

try:
    from PIL import Image, ImageDraw
    PIL_AVAILABLE = True
except ImportError:
    PIL_AVAILABLE = False
    print("Warning: Pillow not installed, ride tile rendering will be unavailable")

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
        print("dont ask to upload new trail:", dont_ask_to_upload_new_trail)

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
        print(f"📁 Received {len(uploaded_files)} files")

        # Get the coordinates the user has been riding on
        print(f"📊 Received ride data: {len(ride_data)} points")
      
        coordinates = []
        for rd in ride_data:
            lng = rd.get("longitude")
            lat = rd.get("latitude")
            if lng is not None and lat is not None:
                coordinates.append([lng, lat])

        print(f"🗺️  Extracted {len(coordinates)} valid coordinates")

        trails = TrailDetectionService.detect_trails_for_ride_with_bounds(coordinates, buffer_meters=5000)
        if len(trails) > 0: 
            print(f"🔍 Detected trails for ride: {trails}")
            
            # Upload ride with the parsed data
            result = uploadRide(userId, ride, ride_data, uploaded_files, [trail.get("id") for trail in trails])

            try:
                user = getUser(userId)
            except Exception as e:
                logging.error(f"Failed to fetch user data for userId {userId}: {e}")
                return jsonify({"msg": "Ride uploaded but failed to fetch user data", "error": str(e)}), 500
            
            # Return a proper Post response (you might need to adjust this based on your uploadRide return value)
            return jsonify({
                "ride": ride,
                "ride_data": ride_data,
                "trails": trails,
                "total_likes": 0,
                "user": user # You might want to fetch the full user object
            }), 200
        
        elif dont_ask_to_upload_new_trail:
            #upload the ride without a trail
            uploadRide(userId, ride, ride_data, uploaded_files, [])
            print("ride uploaded without trail as per user preference")
            return jsonify({"message": "Ride uploaded without trail"}), 200
        
        else:  #no trail detected, ask user to specify new trail in a separate post request
            print("No trails detected for ride, asking user to specify new trail")
            return jsonify({"message": "No trails for ride, please specify a new trail"}), 300
            #the user will send a new request to POST /trails with the ride, uploaded files and info about the new trail
            
    except Exception as e:
        logging.error(f"Error syncing rides for user {userId}: {e}")
        return jsonify({"msg": "Error syncing rides", "error": str(e)}), 500
    


from db.rides.getRides import get_public_rides_within_distance, get_rides_for_heatmap


@ride.route('/heatmap', methods=['GET'])
@requireSupabaseAuth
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
        print(f"Error parsing WKT: {e}")
        return []


from PIL import Image, ImageDraw, ImageChops, ImageFilter

def build_heat_lut(intencity_scale: int = 1):
    """
    0..255 -> RGBA with stops: blue->green->yellow->red
    and alpha ramping up with intensity.
    """
    stops = [
        (0.00, (0,   0, 255)),   # blue
        (0.33, (0, 255,   0)),   # green
        (0.66, (255,255,  0)),   # yellow
        (1.00, (255,  0,  0)),   # red
    ]

    def lerp(a, b, t): return int(a + (b - a) * t)

    lut = []
    for i in range(256):
        v = i / 255.0
        
        # find segment
        for (p0, c0), (p1, c1) in zip(stops, stops[1:]):
            if v <= p1:
                t = 0 if p1 == p0 else (v - p0) / (p1 - p0)
                r = lerp(c0[0], c1[0], t)
                g = lerp(c0[1], c1[1], t)
                b = lerp(c0[2], c1[2], t)
                break
        else:
            r, g, b = stops[-1][1]

        # alpha: transparent when low, stronger when high
        a = int(255 * (v ** 0.85))  # tweak exponent to taste
        lut.append((r, g, b, a))
            
    return lut

@ride.route('/tiles/<int:z>/<int:x>/<int:y>.png', methods=['GET'])
def get_ride_tile(z, x, y):
    if not PIL_AVAILABLE:
        return jsonify({"success": False, "message": "Tile rendering unavailable - Pillow not installed"}), 503

    if z < 8 or z > 18:
        return jsonify({"success": False, "message": "Zoom level must be between 8 and 18"}), 400

    try:
        rides_data = RideOperations.get_rides_in_tile(z, x, y)

        tile_size = 256

        # --- density buffer (grayscale) ---
        density = Image.new('L', (tile_size, tile_size), 0)

        # line width and contribution per ride
        if z <= 10:
            line_width = 2
            blur_radius = 6
            per_ride = 18
        elif z <= 13:
            line_width = 3
            blur_radius = 5
            per_ride = 16
        elif z <= 15:
            line_width = 4
            blur_radius = 4
            per_ride = 14
        else:
            line_width = 5
            blur_radius = 3
            per_ride = 12

        for ride_record in rides_data:
            geom_wkt = ride_record.get('geom_wkt')
            if not geom_wkt:
                continue

            coords = parse_wkt_linestring(geom_wkt)
            if len(coords) < 2:
                continue

            pixel_coords = []
            for lng, lat in coords:
                px, py = lat_lng_to_tile_pixel(lat, lng, z, x, y, tile_size)
                pixel_coords.append((px, py))

            if len(pixel_coords) >= 2:
                # draw into a temp grayscale layer then add to density
                tmp = Image.new('L', (tile_size, tile_size), 0)
                tmp_draw = ImageDraw.Draw(tmp)
                tmp_draw.line(pixel_coords, fill=per_ride, width=line_width, joint='curve')
                density = ImageChops.add(density, tmp)  # saturates at 255 (fine; we normalize after blur)

        # If no data, return transparent tile
        if density.getextrema()[1] == 0:
            img = Image.new('RGBA', (tile_size, tile_size), (0, 0, 0, 0))
            img_bytes = io.BytesIO()
            img.save(img_bytes, format='PNG', optimize=True)
            img_bytes.seek(0)
            response = Response(img_bytes.getvalue(), mimetype='image/png')
            response.headers['Cache-Control'] = 'public, max-age=3600'
            response.headers['Access-Control-Allow-Origin'] = '*'
            return response

        # Blur to create the "radiating" effect
        # High density areas (Red) will blur out into lower density values (Yellow -> Green -> Blue)
        density_blur = density.filter(ImageFilter.GaussianBlur(radius=blur_radius))

        # Colorize using our absolute LUT
        # NO NORMALIZATION step here - we want absolute values to dictate color
        rgba = Image.new('RGBA', (tile_size, tile_size), (0, 0, 0, 0))
        rgba.putdata([ABSOLUTE_HEAT_LUT[p] for p in density_blur.getdata()])

        img_bytes = io.BytesIO()
        rgba.save(img_bytes, format='PNG', optimize=True)
        img_bytes.seek(0)

        response = Response(img_bytes.getvalue(), mimetype='image/png')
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