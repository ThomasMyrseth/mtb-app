import json
import logging
from typing import List, Dict, Any
from datetime import datetime

import psycopg2.extras
from db.pgClient import get_pg_connection
from db.downsample import simplify_for_storage


def _parse_ts(val) -> datetime | None:
    if val is None:
        return None
    if isinstance(val, (int, float)):
        return datetime.fromtimestamp(val / 1000)
    try:
        return datetime.fromisoformat(str(val).replace('Z', '+00:00'))
    except ValueError:
        return None


def upload_ride_metadata(
    user_id: str,
    ride: Dict[str, Any],
    simplified_ride_data: list,
    image_urls: List[str],
) -> None:
    start_time = _parse_ts(ride.get("startTime") or ride.get("started_at") or ride.get("start_time"))
    end_time   = _parse_ts(ride.get("endTime")   or ride.get("ended_at")   or ride.get("end_time"))
    distance  = ride.get("totalDistance") or ride.get("distance", -1)
    top_speed = ride.get("topSpeed")      or ride.get("top_speed", -1)
    now = datetime.now()

    with get_pg_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                INSERT INTO ride (
                    id, created_at, user_id, description, distance, top_speed,
                    likes, title, started_at, ended_at, is_public,
                    total_airtime, time_riding_down, time_riding_up, still_time,
                    laps, is_bikepark_mode,
                    average_heart_rate, active_energy_burned, max_heart_rate,
                    bike_id, bike_name, simplified_ride_data
                ) VALUES (
                    %s, %s, %s, %s, %s, %s,
                    %s, %s, %s, %s, %s,
                    %s, %s, %s, %s,
                    %s, %s,
                    %s, %s, %s,
                    %s, %s, %s
                ) ON CONFLICT (id) DO NOTHING
                """,
                (
                    ride.get("id"), now, user_id, ride.get("description"),
                    round(distance), round(top_speed),
                    0, ride.get("title"), start_time, end_time,
                    ride.get("is_public", True) or ride.get("isPublic", True),
                    ride.get("total_airtime"), ride.get("time_riding_down"),
                    ride.get("time_riding_up"), ride.get("still_time"),
                    ride.get("laps"), ride.get("is_bikepark_mode"),
                    ride.get("average_heart_rate") or None,
                    ride.get("active_energy_burned") or None,
                    ride.get("max_heart_rate") or None,
                    ride.get("bike_id") or ride.get("bikeId") or None,
                    ride.get("bike_name") or ride.get("bikeName") or None,
                    json.dumps(simplified_ride_data),
                )
            )
            if image_urls:
                cur.execute(
                    "UPDATE ride SET images = %s WHERE id = %s",
                    (image_urls, ride.get("id"))
                )
        conn.commit()
    logging.info(f"Ride metadata inserted: {ride.get('id')}")


def insert_ride_data_rows(ride_id: str, ride_data: List[Dict[str, Any]]) -> None:
    now = datetime.now()
    rows = [
        (
            rd.get("id"), now, ride_id,
            _parse_ts(rd.get("timestamp")),
            rd.get("latitude"), rd.get("longitude"), rd.get("altitude"),
            rd.get("accuracy"), rd.get("altitude_accuracy"), rd.get("heading"),
            rd.get("speed"), rd.get("true_heading"), rd.get("heading_accuracy"),
            rd.get("acceleration_x"), rd.get("acceleration_y"), rd.get("acceleration_z"),
            rd.get("horizontal_accuracy"), rd.get("vertical_accuracy"), rd.get("heart_rate"),
        )
        for rd in ride_data
    ]
    with get_pg_connection() as conn:
        with conn.cursor() as cur:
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
                ON CONFLICT (id) DO NOTHING
                """,
                rows,
                page_size=max(len(rows), 500),
            )
        conn.commit()
    logging.info(f"Inserted {len(rows)} ride_data rows for ride {ride_id}")


def uploadRide(userId: str, ride: Dict[str, Any], rideData: List[Dict[str, Any]], image_urls: List[str], trailIds: List[str] = []) -> List[str]:
    start_time = _parse_ts(ride.get("startTime") or ride.get("started_at") or ride.get("start_time"))
    end_time   = _parse_ts(ride.get("endTime")   or ride.get("ended_at")   or ride.get("end_time"))
    distance  = ride.get("totalDistance") or ride.get("distance", -1)
    top_speed = ride.get("topSpeed")      or ride.get("top_speed", -1)

    now = datetime.now()
    ride_id = ride.get("id")
    modifiedRideData = [
        (
            rd.get("id"),
            now,
            ride_id,
            _parse_ts(rd.get("timestamp")),
            rd.get("latitude"),
            rd.get("longitude"),
            rd.get("altitude"),
            rd.get("accuracy"),
            rd.get("altitude_accuracy"),
            rd.get("heading"),
            rd.get("speed"),
            rd.get("true_heading"),
            rd.get("heading_accuracy"),
            rd.get("acceleration_x"),
            rd.get("acceleration_y"),
            rd.get("acceleration_z"),
            rd.get("horizontal_accuracy"),
            rd.get("vertical_accuracy"),
            rd.get("heart_rate"),
        )
        for rd in rideData
    ]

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
                        average_heart_rate, active_energy_burned, max_heart_rate,
                        bike_id, bike_name
                    ) VALUES (
                        %s, %s, %s, %s, %s, %s,
                        %s, %s, %s, %s, %s,
                        %s, %s, %s, %s,
                        %s, %s,
                        %s, %s, %s,
                        %s, %s
                    ) ON CONFLICT (id) DO NOTHING
                    """,
                    (
                        ride.get("id"),
                        now,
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
                        ride.get("bike_id") or ride.get("bikeId") or None,
                        ride.get("bike_name") or ride.get("bikeName") or None,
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
                    ON CONFLICT (id) DO NOTHING
                    """,
                    modifiedRideData,
                    page_size=max(len(modifiedRideData), 500)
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


def upsert_ride_trail_associations(ride_id: str, trail_ids: List[str]) -> None:
    if not trail_ids:
        return
    with get_pg_connection() as conn:
        with conn.cursor() as cur:
            for trail_id in trail_ids:
                cur.execute("SELECT id FROM trails WHERE id = %s", (trail_id,))
                if not cur.fetchone():
                    logging.warning(f"Trail {trail_id} not found, skipping link")
                    continue
                cur.execute(
                    """INSERT INTO rides_at_trails (ride_id, trail_id)
                       VALUES (%s, %s) ON CONFLICT DO NOTHING""",
                    (ride_id, trail_id)
                )
            cur.execute(
                """UPDATE ride
                   SET trail_detection_status = array_append(
                       COALESCE(trail_detection_status, ARRAY[]::varchar[]), 'completed'
                   )
                   WHERE id = %s""",
                (ride_id,)
            )
        conn.commit()


def upsert_ride_unmapped_laps(ride_id: str, unmapped_laps: List[Dict[str, Any]]) -> None:
    with get_pg_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """UPDATE ride
                   SET unmapped_laps = %s,
                       trail_detection_status = array_append(
                           COALESCE(trail_detection_status, ARRAY[]::varchar[]), 'needs_mapping'
                       )
                   WHERE id = %s""",
                (json.dumps(unmapped_laps), ride_id)
            )
        conn.commit()
