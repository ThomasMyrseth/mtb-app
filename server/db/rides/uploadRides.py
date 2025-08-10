import os
import logging
from typing import List, Dict, Optional, Any
from datetime import datetime  # Import datetime class directly
from db.createClient import supabase
from time import time

def uploadRides(userId: str, rides: List[Dict[str, Any]]) -> None:
    for r in rides:
        rideData = r.get("rideData", [])

        try:
            # Handle timestamp conversion - your data appears to be ISO strings, not Unix timestamps
            start_time = r.get("start_time")
            end_time = r.get("end_time")
            
            # If they're ISO strings (like "2025-08-10T13:13:30.087Z"), leave them as is
            # If they're Unix timestamps, convert them
            if isinstance(start_time, (int, float)):
                start_time = datetime.fromtimestamp(start_time / 1000)  # Divide by 1000 if milliseconds
            if isinstance(end_time, (int, float)):
                end_time = datetime.fromtimestamp(end_time / 1000)
            
            supabase.table('ride').insert({
                "id": r.get("id"),
                "created_at": datetime.now().isoformat(),
                "user_id": userId,
                "description": r.get("description"),
                "distance": r.get("total_distance") or -1,
                "top_speed": r.get("top_speed") or -1,
                "likes": 0,
                "title": r.get("title"),
                "started_at": start_time,
                "ended_at": end_time,
                "is_public": r.get("is_public") or False,
                "images": r.get("images") or []
            }).execute()
        except Exception as e:
            print(f"Error uploading ride: {e}")
            logging.error(f"Error uploading ride: {e}")
            raise Exception(f"Error uploading ride: {e}")

        # Process ride data
        modifiedRideData = []
        for rd in rideData:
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

            print("ride data", rd)
            
            modifiedRideData.append({
                "id": rd.get("id"),
                "created_at": datetime.now().isoformat(),
                "ride_id": r.get("id"),
                "timestamp": timestamp,
                "latitude": rd.get("latitude"),
                "longitude": rd.get("longitude"),
                "altitude": rd.get("altitude"),
                "accuracy": rd.get("accuracy"),
                "altitude_accuracy": rd.get("altitude_accuracy"),
                "heading": rd.get("heading"),
                "speed": rd.get("speed"),
            })
        
        try:
            if modifiedRideData:  # Only insert if there's data
                supabase.table('ride_data').insert(modifiedRideData).execute()
        except Exception as e:
            logging.error(f"Error uploading ride data: {e}")
            raise Exception(f"Error uploading ride data: {e}")