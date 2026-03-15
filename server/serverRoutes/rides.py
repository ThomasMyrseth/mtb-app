from flask import request, jsonify, Blueprint, Response
import logging
import math
import io
from auth.requireSupabaseAuth import requireSupabaseAuth

from db.rides.getRides import getMyRides
from services.trailDetectionService import TrailDetectionService
from db.rides.rideOperations import RideOperations
from utils.cache import cache_control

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
# @requireSupabaseAuth
def syncRidesRoute():
    # userId = request.uid
    userId = "7976e5ca-c404-4b8c-af81-c9b2d30f9d03"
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

        print(f"🗺️  Extracted {sum(len(coords) for coords in laps_coordinates.values())} valid coordinates across {len(laps_coordinates)} laps")

        all_detected_trails = []
        unmapped_laps = []

        is_bikepark_mode = ride.get("isBikeparkMode", False) or ride.get("is_bikepark_mode", False)

        for lap, coords in laps_coordinates.items():
            if len(coords) < 2:
                continue
            print("coords'")    
            trails = TrailDetectionService.detect_trails_for_ride(coords)
            print("coords end")
            if len(trails) > 0:
                all_detected_trails.extend(trails)
            else:
                unmapped_laps.append({
                    "lap": lap,
                    "coordinates": coords
                })

        # Remove duplicate trails from all_detected_trails
        unique_trails = {}
        for trail_match in all_detected_trails:
            trail_id = trail_match.get("id")
            if trail_id and trail_id not in unique_trails:
                unique_trails[trail_id] = trail_match

        detected_trails_list = list(unique_trails.values())
        detected_trail_ids = list(unique_trails.keys())

        if len(unmapped_laps) > 0 and not dont_ask_to_upload_new_trail:
            # We found some unmapped descents. Instead of uploading the ride, we will return 300
            # with the unmapped laps data
            print(f"No trails detected for {len(unmapped_laps)} laps, asking user to specify new trails")
            return jsonify({
                "message": "Some laps are in uncharted territory, please specify new trails",
                "unmapped_laps": unmapped_laps,
                "detected_trail_ids": detected_trail_ids
            }), 300
        
        # If we reach here, either everything was mapped, OR dont_ask_to_upload_new_trail is true
        # In either case, we upload the ride with whatever trails we found (which could be empty)
        
        print(f"🔍 Detected total {len(detected_trail_ids)} unique trails for ride")
        
        # Upload ride with the parsed data
        result = uploadRide(userId, ride, ride_data, uploaded_files, detected_trail_ids)

        try:
            user = getUser(userId)
        except Exception as e:
            logging.error(f"Failed to fetch user data for userId {userId}: {e}")
            return jsonify({"msg": "Ride uploaded but failed to fetch user data", "error": str(e)}), 500
        
        # Fire-and-forget push notification
        from services.notificationService import notify_new_ride
        notify_new_ride(userId, ride.get("id") if isinstance(ride, dict) else None)

        # Return a proper Post response
        return jsonify({
            "ride": ride,
            "ride_data": ride_data,
            "trails": detected_trails_list,
            "total_likes": 0,
            "user": user 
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
        print(f"Error parsing WKT: {e}")
        return []


from PIL import Image, ImageDraw, ImageChops, ImageFilter

# def build_heat_lut(intencity_scale: int = 1):
#     """
#     0..255 -> RGBA with stops: blue->green->yellow->red
#     and alpha ramping up with intensity.
#     """
#     stops = [
#         (0.00, (0,   0, 255)),   # blue
#         (0.33, (0, 255,   0)),   # green
#         (0.66, (255,255,  0)),   # yellow
#         (1.00, (255,  0,  0)),   # red
#     ]

#     def lerp(a, b, t): return int(a + (b - a) * t)

#     lut = []
#     for i in range(256):
#         v = i / 255.0
        
#         # find segment
#         for (p0, c0), (p1, c1) in zip(stops, stops[1:]):
#             if v <= p1:
#                 t = 0 if p1 == p0 else (v - p0) / (p1 - p0)
#                 r = lerp(c0[0], c1[0], t)
#                 g = lerp(c0[1], c1[1], t)
#                 b = lerp(c0[2], c1[2], t)
#                 break
#         else:
#             r, g, b = stops[-1][1]

#         # alpha: transparent when low, stronger when high
#         a = int(255 * (v ** 0.85))  # tweak exponent to taste
#         lut.append((r, g, b, a))
            
#     return lut

def lerp_color(c0, c1, t):
    """Linearly interpolate between two RGBA colors"""
    return tuple(int(c0[i] + (c1[i] - c0[i]) * t) for i in range(4))

def build_absolute_heat_lut(per_ride: int):
    """
    Build LUT for 0..255 intensity values.
    We interpret intensity as roughly (#rides * per_ride), then clamp to 255.
    Thresholds are expressed in "rides count" and converted to intensity.
    
    FIXED: Now single rides are visible with minimum alpha of 80.
    """

    # --- colors (tweak to taste) ---
    # Increased base alpha values so single rides are visible
    BLUE   = (  0,  90, 255, 180)  # low density - visible now!
    GREEN  = (  0, 255, 120, 200)  # >=3 rides
    YELLOW = (255, 220,   0, 220)  # >=6 rides
    RED    = (255,  40,  40, 240)  # >=10 rides
    BLACK  = (  0,   0,   0, 255)  # >=20 rides

    # --- thresholds in "rides" (lowered for visibility with few rides) ---
    t_green     = 3   # was 10
    t_yellow    = 6   # was 15
    t_red       = 10  # was 20
    t_black     = 20  # was 50

    # Convert to intensity thresholds (0..255)
    def rides_to_intensity(rides):
        return max(0, min(255, int(rides * per_ride)))

    I1 = rides_to_intensity(t_green)   # start green
    I2 = rides_to_intensity(t_yellow)  # start yellow
    I3 = rides_to_intensity(t_red)     # start red
    I4 = rides_to_intensity(t_black)   # start black

    # Ensure monotonic (in case per_ride is tiny)
    I1 = max(I1, 1)
    I2 = max(I2, I1 + 1)
    I3 = max(I3, I2 + 1)
    I4 = max(I4, I3 + 1)

    # Minimum visible alpha for any non-zero intensity
    MIN_ALPHA = 80

    lut = []
    for p in range(256):
        if p == 0:
            lut.append((0, 0, 0, 0))
            continue

        # Piecewise ramps so boundaries blur nicely
        if p < I1:
            # 0 -> blue (but with minimum visible alpha)
            t = p / float(I1)
            # Start from minimum visible alpha, not 0
            start_color = (BLUE[0], BLUE[1], BLUE[2], MIN_ALPHA)
            lut.append(lerp_color(start_color, BLUE, t))

        elif p < I2:
            # blue -> green
            t = (p - I1) / float(I2 - I1)
            lut.append(lerp_color(BLUE, GREEN, t))

        elif p < I3:
            # green -> yellow
            t = (p - I2) / float(I3 - I2)
            lut.append(lerp_color(GREEN, YELLOW, t))

        elif p < I4:
            # yellow -> red
            t = (p - I3) / float(I4 - I3)
            lut.append(lerp_color(YELLOW, RED, t))

        else:
            # red -> black (and then stay black)
            # We'll ramp quickly to black, then clamp.
            # Make the ramp span up to +25 intensity, then clamp to black.
            ramp_end = min(255, I4 + 25)
            if p < ramp_end:
                t = (p - I4) / float(ramp_end - I4)
                lut.append(lerp_color(RED, BLACK, t))
            else:
                lut.append(BLACK)

    return lut

def render_debug_black_lines(rides_data, z, x, y, tile_size=256):
    """
    DEBUG: Simple black line rendering without blur/interpolation.
    Returns an RGBA image with black lines.
    """
    img = Image.new('RGBA', (tile_size, tile_size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    
    lines_drawn = 0
    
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
        
        # Debug: print pixel coordinate bounds
        if pixel_coords:
            xs = [p[0] for p in pixel_coords]
            ys = [p[1] for p in pixel_coords]
            print(f"DEBUG pixel bounds: x=[{min(xs):.1f}, {max(xs):.1f}], y=[{min(ys):.1f}, {max(ys):.1f}]")
            
            # Check if ANY part of the line is within tile bounds
            in_tile = any(0 <= px <= tile_size and 0 <= py <= tile_size for px, py in pixel_coords)
            print(f"DEBUG line in tile bounds: {in_tile}")
        
        if len(pixel_coords) >= 2:
            # Draw thick black line
            draw.line(pixel_coords, fill=(0, 0, 0, 255), width=5)
            lines_drawn += 1
    
    print(f"DEBUG: Drew {lines_drawn} lines on tile z={z}/x={x}/y={y}")
    return img


@ride.route('/tiles/<int:z>/<int:x>/<int:y>.png', methods=['GET'])
def get_ride_tile(z, x, y):
    if not PIL_AVAILABLE:
        return jsonify({"success": False, "message": "Tile rendering unavailable - Pillow not installed"}), 503

    if z < 6 or z > 18:
        return jsonify({"success": False, "message": "Zoom level must be between 8 and 18"}), 400

    try:
        rides_data = RideOperations.get_rides_in_tile(z, x, y)
        print("rides_data: ", rides_data)

        tile_size = 256

        # ===== DEBUG MODE: Use simple black lines =====
        DEBUG_MODE = False  # Set to True to debug with black lines
        if DEBUG_MODE:
            print(f"DEBUG: Rendering tile z={z}/x={x}/y={y} with {len(rides_data)} rides")
            # Print tile bounds for debugging
            lat_min, lon_min, lat_max, lon_max = tile_to_lat_lng(z, x, y)
            print(f"DEBUG tile bounds: lat=[{lat_min:.6f}, {lat_max:.6f}], lon=[{lon_min:.6f}, {lon_max:.6f}]")
            
            img = render_debug_black_lines(rides_data, z, x, y, tile_size)
            img_bytes = io.BytesIO()
            img.save(img_bytes, format='PNG', optimize=True)
            img_bytes.seek(0)
            response = Response(img_bytes.getvalue(), mimetype='image/png')
            response.headers['Cache-Control'] = 'no-cache'  # Don't cache debug tiles
            response.headers['Access-Control-Allow-Origin'] = '*'
            return response
        # ===== END DEBUG MODE =====

        # --- Snap Map-style glow rendering ---
        # We'll create two layers: 
        # 1. A wide, soft outer glow (blurred blue)
        # 2. A bright, sharp inner core (cyan/white)

        # line width settings per zoom
        if z <= 10:
            core_width = 2
            glow_width = 8
            blur_radius = 8
        elif z <= 13:
            core_width = 3
            glow_width = 12
            blur_radius = 10
        elif z <= 15:
            core_width = 4
            glow_width = 16
            blur_radius = 12
        else:
            core_width = 5
            glow_width = 20
            blur_radius = 14

        # Create layers
        glow_layer = Image.new('L', (tile_size, tile_size), 0)
        core_layer = Image.new('L', (tile_size, tile_size), 0)
        glow_draw = ImageDraw.Draw(glow_layer)
        core_draw = ImageDraw.Draw(core_layer)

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
                # Draw outer glow (wide, will be blurred)
                glow_draw.line(pixel_coords, fill=255, width=glow_width, joint='curve')
                # Draw bright core (thin, sharp)
                core_draw.line(pixel_coords, fill=255, width=core_width, joint='curve')

        # If no data, return transparent tile
        if glow_layer.getextrema()[1] == 0:
            img = Image.new('RGBA', (tile_size, tile_size), (0, 0, 0, 0))
            img_bytes = io.BytesIO()
            img.save(img_bytes, format='PNG', optimize=True)
            img_bytes.seek(0)
            response = Response(img_bytes.getvalue(), mimetype='image/png')
            response.headers['Cache-Control'] = 'public, max-age=3600'
            response.headers['Access-Control-Allow-Origin'] = '*'
            return response

        # Blur the glow layer for soft radiating effect
        glow_blurred = glow_layer.filter(ImageFilter.GaussianBlur(radius=blur_radius))
        
        # Light blur on core for slight softness
        core_blurred = core_layer.filter(ImageFilter.GaussianBlur(radius=2))

        # Build the final RGBA image
        rgba = Image.new('RGBA', (tile_size, tile_size), (0, 0, 0, 0))
        
        # Glow color (vibrant blue)
        GLOW_COLOR = (0, 120, 255)  # Bright blue
        # Core color (bright cyan/white for luminosity)
        CORE_COLOR = (100, 220, 255)  # Bright cyan
        
        glow_data = list(glow_blurred.getdata())
        core_data = list(core_blurred.getdata())
        
        result_pixels = []
        for i in range(len(glow_data)):
            glow_intensity = glow_data[i]
            core_intensity = core_data[i]
            
            if glow_intensity == 0 and core_intensity == 0:
                result_pixels.append((0, 0, 0, 0))
                continue
            
            # Calculate glow contribution (outer blue glow)
            glow_alpha = int(glow_intensity * 0.7)  # Softer outer glow
            
            # Calculate core contribution (bright center)
            core_alpha = core_intensity  # Full intensity for bright core
            
            # Blend: core on top of glow
            # Glow base color
            r = GLOW_COLOR[0]
            g = GLOW_COLOR[1]
            b = GLOW_COLOR[2]
            a = glow_alpha
            
            # Add core luminosity on top
            if core_intensity > 0:
                t = core_intensity / 255.0
                # Lerp towards bright cyan core
                r = int(r + (CORE_COLOR[0] - r) * t)
                g = int(g + (CORE_COLOR[1] - g) * t)
                b = int(b + (CORE_COLOR[2] - b) * t)
                # Boost alpha for core
                a = min(255, glow_alpha + core_alpha)
            
            result_pixels.append((r, g, b, a))
        
        rgba.putdata(result_pixels)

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