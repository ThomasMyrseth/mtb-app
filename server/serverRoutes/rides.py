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
import json
import uuid
@ride.route('/sync', methods=['POST'])
@requireSupabaseAuth
def syncRidesRoute():
    userId = request.uid
    print(f"---SYNC RIDES FOR USER {userId}---")

    if not userId:
        return jsonify({"msg": "Missing userId"}), 400

    try:
        # Extract ride JSON
        ride_json_str = request.form.get("ride")
        if not ride_json_str:
            return jsonify({"msg": "Missing ride data"}), 400
        
        # Parse the JSON string
        full_ride = json.loads(ride_json_str)
        ride = full_ride.get("ride")
        ride_data = full_ride.get("rideData")
        newTrail = full_ride.get("newTrail", None)

        # Extract files
        uploaded_files = request.files.getlist("files")  # list of FileStorage objects

        #get the trails the user has been riding on
        print(f"received ride data {ride_data[:5] if len(ride_data) > 5 else ride_data}")
        coordinates = []
        for rd in ride_data:
            lng = rd.get("longitude")
            lat = rd.get("latitude")
            coordinates.append([lng, lat])

        if not newTrail: #this is an old trail without user spesified trails
            trails = TrailDetectionService.detect_trails_for_ride_with_bounds(coordinates, buffer_meters=5000)
            print(f"Detected trails for ride: {trails}")
            uploadRide(userId, ride, ride_data, uploaded_files, [trail.get("id") for trail in trails])
            return jsonify({"msg": "Ride synced successfully"}), 200
        
        else: #user has specified a new trail
            print(f"User specified new trail {newTrail}")
            # Create the trail first
            result = TrailOperations.insert_trails([newTrail], userId)
            
            if not result.get('success', False):
                return jsonify({"msg": "Failed to create new trail", "error": result.get('error', 'Unknown error')}), 500
            
            # Get the trail IDs from the insertion result
            trail_ids = result.get('trail_ids', [])
            if not trail_ids:
                return jsonify({"msg": "No trail IDs returned from trail creation"}), 500
            
            print(f"Created trail with ID: {trail_ids[0]}")
            
            # Add a small delay to ensure database transaction is committed
            import time
            time.sleep(0.1)
            
            # Double-check that the trail exists before uploading ride
            trail_verification = TrailOperations.get_trail_by_id(trail_ids[0])
            if not trail_verification:
                print(f"ERROR: Trail {trail_ids[0]} was not found after insertion!")
                return jsonify({"msg": f"Trail {trail_ids[0]} was not properly created"}), 500
            else:
                print(f"Trail verification successful for ID: {trail_ids[0]}")
            
            uploadRide(userId, ride, ride_data, uploaded_files, trail_ids)
            return jsonify({"msg": "Ride with new trail synced successfully"}), 200
    except Exception as e:
        print(f"Error syncing rides: {e}")
        return jsonify({"msg": "Error syncing rides", "error": str(e)}), 500