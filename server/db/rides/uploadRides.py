import math
import logging
from typing import List, Dict, Any
from datetime import datetime

from db.createClient import get_supabase
from time import time
from werkzeug.datastructures import FileStorage

def uploadRide(userId: str, ride :Dict[str, Any], rideData: List[Dict[str, Any]], uploaded_files: List[FileStorage], trailIds :List[str]) -> List[str]:
    """Upload a ride and return the list of uploaded image URLs."""
    supabase = get_supabase()

    try:
        # Handle timestamp conversion - your data appears to be ISO strings, not Unix timestamps
        # Try both camelCase (from Swift) and snake_case
        start_time = ride.get("startTime") or ride.get("started_at") or ride.get("start_time")
        end_time = ride.get("endTime") or ride.get("ended_at") or ride.get("end_time")

        # If they're ISO strings (like "2025-08-10T13:13:30.087Z"), leave them as is
        # If they're Unix timestamps, convert them
        if isinstance(start_time, (int, float)):
            start_time = datetime.fromtimestamp(start_time / 1000)  # Divide by 1000 if milliseconds
        if isinstance(end_time, (int, float)):
            end_time = datetime.fromtimestamp(end_time / 1000)

        # Get distance and top_speed from ride object
        distance = ride.get("totalDistance") or ride.get("distance", -1)
        top_speed = ride.get("topSpeed") or ride.get("top_speed", -1)

        print(f"Inserting into supabase: ride id {ride.get('id')}, user id {userId}, distance {distance}, top speed {top_speed}, start time {start_time}, end time {end_time}")

        supabase.table('ride').insert({
            "id": ride.get("id"),
            "created_at": datetime.now().isoformat(),
            "user_id": userId,
            "description": ride.get("description"),
            "distance": round(distance),
            "top_speed": round(top_speed), #round of to an int
            "likes": 0,
            "title": ride.get("title"),
            "started_at": start_time,
            "ended_at": end_time,
            "is_public": ride.get("is_public", True) or ride.get("isPublic", True),
            "total_airtime": ride.get("total_airtime"),
            "time_riding_down": ride.get("time_riding_down"),
            "time_riding_up": ride.get("time_riding_up"),
            "still_time": ride.get("still_time"),
            "laps": ride.get("laps"),
            "is_bikepark_mode": ride.get("is_bikepark_mode"),
        }).execute()
    except Exception as e:
        print(f"Error uploading ride: {e}")
        logging.error(f"Error uploading ride: {e}")
        raise Exception(f"Error uploading ride: {e}")
    

    image_urls = []
    try:
        for file in uploaded_files:
            print(f"Uploading file: {file}")
            # Get file details from FileStorage object
            file_name = file.filename or f"image_{int(time())}"
            storage_path = f"{userId}/{ride.get('id')}/{file_name}"

            # Read file content as bytes
            file_bytes = file.read()

            # Get mimetype from FileStorage object
            content_type = file.content_type or "image/jpeg"

            # Upload to Supabase Storage
            response = supabase.storage.from_("ride-images").upload(
                path=storage_path,
                file=file_bytes,
                file_options={"content-type": content_type}
            )

            if not response:
                print(f"Error uploading {file_name}")
                raise Exception(f"Error uploading {file_name}")
            
            # Generate the public URL for the uploaded image
            public_url = supabase.storage.from_("ride-images").get_public_url(storage_path)
            image_urls.append(public_url)
                
            print(f"Successfully uploaded {file_name} to {storage_path}")
        
        # Update the ride record with image URLs if any images were uploaded
        if image_urls:
            supabase.table('ride').update({
                "images": image_urls
            }).eq('id', ride.get('id')).execute()
            
    except Exception as e:
        print(f"Error processing images: {e}")
        logging.error(f"Error processing images: {e}")
        raise Exception(f"Error processing images: {e}")

    # Process ride data
    modifiedRideData = []
    for i in range(len(rideData)-1): #we will not save the last GPS point, but thats fine
        rd = rideData[i]
        next_rd = rideData[i+1]
        # Handle timestamp conversion for ride data points
        timestamp = rd.get("timestamp")
        if isinstance(timestamp, (int, float)):
            timestamp = datetime.fromtimestamp(timestamp / 1000).isoformat()
        elif isinstance(timestamp, str):
            try:
                timestamp_float = float(timestamp)
                timestamp = datetime.fromtimestamp(timestamp_float / 1000).isoformat()
            except ValueError:
                pass

        #calculate the speed
        # Parse ISO timestamp strings to datetime objects
        current_time = datetime.fromisoformat(rd.get("timestamp", "").replace('Z', '+00:00'))
        next_time = datetime.fromisoformat(next_rd.get("timestamp", "").replace('Z', '+00:00'))

        time_diff_seconds = (next_time - current_time).total_seconds()

        # Calculate distance using Haversine formula for more accuracy
        lat1, lon1 = math.radians(rd.get("latitude", 0)), math.radians(rd.get("longitude", 0))
        lat2, lon2 = math.radians(next_rd.get("latitude", 0)), math.radians(next_rd.get("longitude", 0))

        dlat = lat2 - lat1
        dlon = lon2 - lon1

        a = math.sin(dlat/2)**2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon/2)**2
        c = 2 * math.asin(math.sqrt(a))
        distance_meters = 6371000 * c  # Earth radius in meters

        if time_diff_seconds > 0:
            speed = distance_meters / time_diff_seconds  # meters per second
            speed = round(speed, 1) #rounding of with 1 decimal
        else:
            speed = 0

        modifiedRideData.append({
            "id": rd.get("id"),
            "created_at": datetime.now().isoformat(),
            "ride_id": ride.get("id"),
            "timestamp": timestamp,
            "latitude": rd.get("latitude"),
            "longitude": rd.get("longitude"),
            "altitude": rd.get("altitude"),
            "accuracy": rd.get("accuracy"),
            "altitude_accuracy": rd.get("altitude_accuracy"),
            "heading": rd.get("heading"),
            "speed": speed,
            "true_heading": rd.get("true_heading"),
            "heading_accuracy": rd.get("heading_accuracy"),
            "acceleration_x": rd.get("acceleration_x"),
            "acceleration_y": rd.get("acceleration_y"),
            "acceleration_z": rd.get("acceleration_z"),
            "horizontal_accuracy": rd.get("horizontal_accuracy"),
            "vertical_accuracy": rd.get("vertical_accuracy"),
            "heart_rate": rd.get("heart_rate") or rd.get("heartRate"),
        })
    
    try:
        if modifiedRideData:  # Only insert if there's data
            supabase.table('ride_data').insert(modifiedRideData).execute()
    except Exception as e:
        logging.error(f"Error uploading ride data: {e}")
        raise Exception(f"Error uploading ride data: {e}")
    
    try:
        print(f"Attempting to link ride {ride.get('id')} to trails: {trailIds}")

        # First verify that all trails exist before attempting to link
        for trailId in trailIds:
            trail_check = supabase.table('trails').select('id').eq('id', trailId).execute()
            if not trail_check.data:
                print(f"ERROR: Trail {trailId} does not exist in trails table!")
                raise Exception(f"Trail {trailId} does not exist in trails table")
            else:
                print(f"Confirmed trail {trailId} exists in trails table")

        # Now attempt to link the ride to trails
        for trailId in trailIds:
            print(f"Linking ride {ride.get('id')} to trail {trailId}")
            supabase.table('rides_at_trails').insert({
                "ride_id": ride.get("id"),
                "trail_id": trailId
            }).execute()
            print(f"Successfully linked ride {ride.get('id')} to trail {trailId}")
    except Exception as e:
        logging.error(f"Error linking ride to trails: {e}")
        print(f"Error linking ride to trails: {e}")
        raise Exception(f"Error linking ride to trails: {e}")

    # Note: Ride geometry is now built automatically via database trigger
    # (trigger_build_ride_geometry) which fires AFTER ride_data insert
    print(f"Ride {ride.get('id')} uploaded - geometry will be built by database trigger")

    return image_urls
