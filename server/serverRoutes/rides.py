from operator import ge
from turtle import up
from flask import request, jsonify, Blueprint
from flask import request, jsonify
from auth.tokenUtils import requireSupabaseAuth

from db.rides.getRides import getMyRides
from services.trailDetectionService import TrailDetectionService

ride = Blueprint('ride', __name__, url_prefix='/ride')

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
        print(f"Error retrieving rides: {e}")
        return jsonify({"msg": "Error retrieving rides", "error": str(e)}), 500
    

from db.rides.getRides import getAllRidesEver
@ride.route('/all-rides', methods=['GET'])
@requireSupabaseAuth
def getAllRidesRoute():    
    try:
        rides = getAllRidesEver()
        return jsonify(rides), 200  # allow to send an empty list if no rides found
    except Exception as e:
        print(f"Error retrieving all rides: {e}")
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
        new_trail_json_str = request.form.get("newTrail")
        
        print(f"📋 Form fields received:")
        print(f"  ride: {ride_json_str[:100] if ride_json_str else None}...")
        print(f"  rideData: {ride_data_json_str[:100] if ride_data_json_str else None}...")
        print(f"  newTrail: {new_trail_json_str[:100] if new_trail_json_str else None}...")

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
            newTrail = json.loads(new_trail_json_str) if new_trail_json_str else None
        except json.JSONDecodeError as e:
            print(f"❌ JSON parsing error: {e}")
            return jsonify({"msg": "Invalid JSON data", "error": str(e)}), 400

        # Extract files
        uploaded_files = request.files.getlist("files")  # list of FileStorage objects
        print(f"📁 Received {len(uploaded_files)} files")

        # Get the trails the user has been riding on
        print(f"📊 Received ride data: {len(ride_data)} points")
      
        coordinates = []
        for rd in ride_data:
            lng = rd.get("longitude")
            lat = rd.get("latitude")
            if lng is not None and lat is not None:
                coordinates.append([lng, lat])

        print(f"🗺️  Extracted {len(coordinates)} valid coordinates")

        if not newTrail:  # this is an old trail without user specified trails
            trails = TrailDetectionService.detect_trails_for_ride_with_bounds(coordinates, buffer_meters=5000)
            print(f"🔍 Detected trails for ride: {trails}")
            
            # Upload ride with the parsed data
            result = uploadRide(userId, ride, ride_data, uploaded_files, [trail.get("id") for trail in trails])

            try:
                user = getUser(userId)
            except Exception as e:
                print(f"⚠️ Warning: Failed to fetch user data for userId {userId}: {e}")
                return jsonify({"msg": "Ride uploaded but failed to fetch user data", "error": str(e)}), 500
            
            # Return a proper Post response (you might need to adjust this based on your uploadRide return value)
            return jsonify({
                "ride": ride,
                "ride_data": ride_data,
                "trails": trails,
                "total_likes": 0,
                "user": user # You might want to fetch the full user object
            }), 200
        
        else:  # user has specified a new trail
            print(f"🆕 User specified new trail {newTrail}")
            # Create the trail first
            result = TrailOperations.insert_trails([newTrail], userId)
            
            if not result.get('success', False):
                return jsonify({"msg": "Failed to create new trail", "error": result.get('error', 'Unknown error')}), 500
            
            # Get the trail IDs from the insertion result
            trail_ids = result.get('trail_ids', [])
            if not trail_ids:
                return jsonify({"msg": "No trail IDs returned from trail creation"}), 500
            
            print(f"✅ Created trail with ID: {trail_ids[0]}")
            
            # Add a small delay to ensure database transaction is committed
            import time
            time.sleep(0.1)
            
            # Double-check that the trail exists before uploading ride
            trail_verification = TrailOperations.get_trail_by_id(trail_ids[0])
            if not trail_verification:
                print(f"❌ ERROR: Trail {trail_ids[0]} was not found after insertion!")
                return jsonify({"msg": f"Trail {trail_ids[0]} was not properly created"}), 500
            else:
                print(f"✅ Trail verification successful for ID: {trail_ids[0]}")
            
            # Upload ride with the parsed data
            result = uploadRide(userId, ride, ride_data, uploaded_files, trail_ids)
            
            # Return a proper Post response
            return jsonify({
                "ride": ride,
                "ride_data": ride_data,
                "trails": [trail_verification],  # Include the newly created trail
                "total_likes": 0,
                "user": {
                    "id": userId,
                    "created_at": datetime.now().isoformat() + "Z",
                    "firstname": user.get("firstname", "Unknown"),
                    "lastname": user.get("lastname", "Unknown"),
                    "email": user.get("email", "Unknown"),
                    "nationality": user.get("nationality", "Unknown"),
                    "profile_image_url": user.get("profile_image_url", "Unknown"),
                    "bio": user.get("bio", "Unknown"),
                    "location": None
                }
            }), 200
            
    except Exception as e:
        print(f"💥 Error syncing rides: {e}")
        return jsonify({"msg": "Error syncing rides", "error": str(e)}), 500
    


from db.rides.getRides import get_public_rides_within_distance
@ride.route('/nearby', methods=['GET'])
# @requireSupabaseAuth  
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
        print(f"Error fetching nearby trails: {e}")
        return jsonify({
            "success": False,
            "message": "Error fetching nearby trails",
            "error": str(e)
        }), 500
