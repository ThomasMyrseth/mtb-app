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
import json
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

        # Extract files
        uploaded_files = request.files.getlist("files")  # list of FileStorage objects

        #get the trails the user has been riding on
        print(f"received ride data {ride_data[:5]}")
        coordinates = []
        for rd in ride_data:
            lng = rd.get("longitude")
            lat = rd.get("latitude")
        coordinates.append([lng, lat])

        trails = TrailDetectionService.detect_trails_for_ride_with_bounds(coordinates, buffer_meters=5000)
        print(f"Detected trails for ride: {trails}")

        uploadRide(userId, ride, ride_data, uploaded_files)

        return jsonify({"msg": "Ride synced successfully"}), 200
    except Exception as e:
        print(f"Error syncing rides: {e}")
        return jsonify({"msg": "Error syncing rides", "error": str(e)}), 500