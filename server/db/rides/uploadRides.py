import json
import math
import logging
from typing import List, Dict, Any
from datetime import datetime

import psycopg2.extras
from db.pgClient import get_pg_connection
from db.downsample import simplify_for_storage

def uploadRide(userId: str, ride: Dict[str, Any], rideData: List[Dict[str, Any]], image_urls: List[str], trailIds: List[str]) -> List[str]:
    start_time = ride.get("startTime") or ride.get("started_at") or ride.get("start_time")
    end_time   = ride.get("endTime")   or ride.get("ended_at")   or ride.get("end_time")
    if isinstance(start_time, (int, float)):
        start_time = datetime.fromtimestamp(start_time / 1000)
    if isinstance(end_time, (int, float)):
        end_time = datetime.fromtimestamp(end_time / 1000)
    distance  = ride.get("totalDistance") or ride.get("distance", -1)
    top_speed = ride.get("topSpeed")      or ride.get("top_speed", -1)

    modifiedRideData = []
    for i in range(len(rideData) - 1):
        rd      = rideData[i]
        next_rd = rideData[i + 1]
        timestamp = rd.get("timestamp")
        if isinstance(timestamp, (int, float)):
            timestamp = datetime.fromtimestamp(timestamp / 1000).isoformat()
        elif isinstance(timestamp, str):
            try:
                timestamp = datetime.fromtimestamp(float(timestamp) / 1000).isoformat()
            except ValueError:
                pass

        current_time = datetime.fromisoformat(rd.get("timestamp", "").replace('Z', '+00:00'))
        next_time    = datetime.fromisoformat(next_rd.get("timestamp", "").replace('Z', '+00:00'))
        time_diff    = (next_time - current_time).total_seconds()

        lat1, lon1 = math.radians(rd.get("latitude", 0)),      math.radians(rd.get("longitude", 0))
        lat2, lon2 = math.radians(next_rd.get("latitude", 0)), math.radians(next_rd.get("longitude", 0))
        dlat, dlon = lat2 - lat1, lon2 - lon1
        a = math.sin(dlat/2)**2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon/2)**2
        dist_m = 6371000 * 2 * math.asin(math.sqrt(a))

        speed = round(dist_m / time_diff, 1) if time_diff > 0 else 0

        modifiedRideData.append((
            rd.get("id"),
            datetime.now().isoformat(),
            ride.get("id"),
            timestamp,
            rd.get("latitude"),
            rd.get("longitude"),
            rd.get("altitude"),
            rd.get("accuracy"),
            rd.get("altitude_accuracy"),
            rd.get("heading"),
            speed,
            rd.get("true_heading"),
            rd.get("heading_accuracy"),
            rd.get("acceleration_x"),
            rd.get("acceleration_y"),
            rd.get("acceleration_z"),
            rd.get("horizontal_accuracy"),
            rd.get("vertical_accuracy"),
            rd.get("heart_rate") or rd.get("heartRate"),
        ))

    with get_pg_connection() as conn:
        with conn.cursor() as cur:
            # Insert ride
            try:
                cur.execute(
                    """
                    INSERT INTO ride (
                        id, created_at, user_id, description, distance, top_speed,
                        likes, title, started_at, ended_at, is_public,
                        total_airtime, time_riding_down, time_riding_up, still_time,
                        laps, is_bikepark_mode,
                        average_heart_rate, active_energy_burned, max_heart_rate
                    ) VALUES (
                        %s, %s, %s, %s, %s, %s,
                        %s, %s, %s, %s, %s,
                        %s, %s, %s, %s,
                        %s, %s,
                        %s, %s, %s
                    )
                    """,
                    (
                        ride.get("id"),
                        datetime.now().isoformat(),
                        userId,
                        ride.get("description"),
                        round(distance),
                        round(top_speed),
                        0,
                        ride.get("title"),
                        start_time,
                        end_time,
                        ride.get("is_public", True) or ride.get("isPublic", True),
                        ride.get("total_airtime"),
                        ride.get("time_riding_down"),
                        ride.get("time_riding_up"),
                        ride.get("still_time"),
                        ride.get("laps"),
                        ride.get("is_bikepark_mode"),
                        ride.get("average_heart_rate") or None,
                        ride.get("active_energy_burned") or None,
                        ride.get("max_heart_rate") or None,
                    )
                )
            except Exception as e:
                logging.error(f"Error inserting ride: {e}")
                raise Exception(f"Error uploading ride: {e}")

            # Update image URLs
            if image_urls:
                try:
                    cur.execute(
                        "UPDATE ride SET images = %s WHERE id = %s",
                        (image_urls, ride.get("id"))
                    )
                except Exception as e:
                    logging.error(f"Error saving image URLs: {e}")
                    raise Exception(f"Error saving image URLs: {e}")

            # Bulk insert ride_data
            try:
                print(f"Bulk inserting {len(modifiedRideData)} ride_data rows")
                psycopg2.extras.execute_values(
                    cur,
                    """
                    INSERT INTO ride_data (
                        id, created_at, ride_id, timestamp,
                        latitude, longitude, altitude, accuracy,
                        altitude_accuracy, heading, speed, true_heading,
                        heading_accuracy, acceleration_x, acceleration_y, acceleration_z,
                        horizontal_accuracy, vertical_accuracy, heart_rate
                    ) VALUES %s
                    """,
                    modifiedRideData,
                    page_size=500
                )
            except Exception as e:
                logging.error(f"Error uploading ride data: {e}")
                raise Exception(f"Error uploading ride data: {e}")

            # Store downsampled ride data for feed display
            try:
                simplified = simplify_for_storage(rideData)
                cur.execute(
                    "UPDATE ride SET simplified_ride_data = %s WHERE id = %s",
                    (json.dumps(simplified), ride.get("id"))
                )
            except Exception as e:
                logging.error(f"Error storing simplified ride data: {e}")

            # Verify trails exist and link them
            try:
                print(f"Linking ride {ride.get('id')} to trails: {trailIds}")
                for trailId in trailIds:
                    cur.execute("SELECT id FROM trails WHERE id = %s", (trailId,))
                    if not cur.fetchone():
                        raise Exception(f"Trail {trailId} does not exist in trails table")
                    cur.execute(
                        "INSERT INTO rides_at_trails (ride_id, trail_id) VALUES (%s, %s)",
                        (ride.get("id"), trailId)
                    )
                    print(f"Linked ride {ride.get('id')} to trail {trailId}")
            except Exception as e:
                logging.error(f"Error linking ride to trails: {e}")
                raise Exception(f"Error linking ride to trails: {e}")

        conn.commit()

    print(f"Ride {ride.get('id')} uploaded - geometry will be built by database trigger")
    return image_urls
