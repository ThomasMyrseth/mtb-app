import json
import logging
import os
import threading
import uuid

import requests
from flask import Blueprint, jsonify, request

from db.database import db
from db.rides.getRides import get_ride_data_for_ride
from db.rides.uploadRides import upsert_ride_trail_associations, upsert_ride_unmapped_laps
from db.segments.gets import get_segments_by_trail_ids
from db.segments.inserts import upsert_segment_ride_best_time
from db.trails.trailReviews import has_trail_review
from services.notificationService import notify_trail_review_ready, notify_trails_need_mapping, notify_new_ride
from services.segmentDetectionService import SegmentDetectionService
from services.trailDetectionService import TrailDetectionService

tasks_bp = Blueprint('tasks', __name__, url_prefix='/tasks')

_QUEUE = "trail-detection"
_LOCATION = "europe-west3"
_IS_DEV = os.environ.get("FLASK_ENV", "").lower() == "dev"


def _call_detect_endpoint_directly(user_id: str, ride_id: str, laps_coordinates: dict) -> None:
    server_url = os.environ.get("SERVER_URL", "http://localhost:8080")
    try:
        requests.post(
            f"{server_url}/tasks/detect-trails-and-segments",
            json={"user_id": user_id, "ride_id": ride_id, "laps_coordinates": laps_coordinates},
            timeout=300,
        )
    except Exception as e:
        logging.error(f"Dev: direct trail detection call failed for ride {ride_id}: {e}")


def enqueue_trail_detection(user_id: str, ride_id: str, laps_coordinates: dict) -> None:
    if _IS_DEV:
        print("Dev: Enqueuing trail detection by calling endpoint directly")
        t = threading.Thread(
            target=_call_detect_endpoint_directly,
            args=(user_id, ride_id, laps_coordinates),
            daemon=True,
        )
        t.start()
        logging.info(f"Dev: started background trail detection thread for ride {ride_id}")
        return

    try:
        from google.cloud import tasks_v2
        client = tasks_v2.CloudTasksClient()
        queue = client.queue_path(os.environ["GOOGLE_PROJECT_ID"], _LOCATION, _QUEUE)
        payload = json.dumps({
            "user_id": user_id,
            "ride_id": ride_id,
            "laps_coordinates": laps_coordinates,
        }).encode()
        task = {
            "http_request": {
                "http_method": tasks_v2.HttpMethod.POST,
                "url": f"{os.environ['SERVER_URL']}/tasks/detect-trails-and-segments",
                "headers": {"Content-Type": "application/json"},
                "body": payload,
                "oidc_token": {
                    "service_account_email": os.environ["SERVICE_ACCOUNT_EMAIL"]
                },
            }
        }
        client.create_task(parent=queue, task=task)
        logging.info(f"Enqueued trail detection for ride {ride_id}")
    except Exception as e:
        logging.error(f"Failed to enqueue trail detection for ride {ride_id}: {e}")


def _call_notify_new_ride_directly(actor_id: str, ride_id: str) -> None:
    server_url = os.environ.get("SERVER_URL", "http://localhost:8080")
    try:
        requests.post(
            f"{server_url}/tasks/notify-new-ride",
            json={"actor_id": actor_id, "ride_id": ride_id},
            timeout=60,
        )
    except Exception as e:
        logging.error(f"Dev: notify-new-ride call failed for ride {ride_id}: {e}")


def enqueue_notify_new_ride(actor_id: str, ride_id: str) -> None:
    if _IS_DEV:
        t = threading.Thread(
            target=_call_notify_new_ride_directly,
            args=(actor_id, ride_id),
            daemon=True,
        )
        t.start()
        logging.info(f"Dev: started background notify-new-ride thread for ride {ride_id}")
        return

    try:
        from google.cloud import tasks_v2
        client = tasks_v2.CloudTasksClient()
        queue = client.queue_path(os.environ["GOOGLE_PROJECT_ID"], _LOCATION, _QUEUE)
        payload = json.dumps({"actor_id": actor_id, "ride_id": ride_id}).encode()
        task = {
            "http_request": {
                "http_method": tasks_v2.HttpMethod.POST,
                "url": f"{os.environ['SERVER_URL']}/tasks/notify-new-ride",
                "headers": {"Content-Type": "application/json"},
                "body": payload,
                "oidc_token": {
                    "service_account_email": os.environ["SERVICE_ACCOUNT_EMAIL"]
                },
            }
        }
        client.create_task(parent=queue, task=task)
        logging.info(f"Enqueued notify-new-ride for ride {ride_id}")
    except Exception as e:
        logging.error(f"Failed to enqueue notify-new-ride for ride {ride_id}: {e}")


def _call_process_ride_data_directly(user_id: str, ride_id: str, ride_data: list) -> None:
    server_url = os.environ.get("SERVER_URL", "http://localhost:8080")
    try:
        requests.post(
            f"{server_url}/tasks/process-ride-data",
            json={"user_id": user_id, "ride_id": ride_id, "ride_data": ride_data},
            timeout=300,
        )
    except Exception as e:
        logging.error(f"Dev: process-ride-data call failed for ride {ride_id}: {e}")


def enqueue_ride_data_processing(user_id: str, ride_id: str, storage_ref: str) -> None:
    if _IS_DEV:
        from services.rideDataStorage import load_ride_data
        ride_data = load_ride_data(storage_ref)
        if ride_data is None:
            logging.error(f"Dev: failed to load ride data from {storage_ref}")
            return
        t = threading.Thread(
            target=_call_process_ride_data_directly,
            args=(user_id, ride_id, ride_data),
            daemon=True,
        )
        t.start()
        logging.info(f"Dev: started background process-ride-data thread for ride {ride_id}")
        return

    try:
        from google.cloud import tasks_v2
        client = tasks_v2.CloudTasksClient()
        queue = client.queue_path(os.environ["GOOGLE_PROJECT_ID"], _LOCATION, _QUEUE)
        payload = json.dumps({
            "user_id": user_id,
            "ride_id": ride_id,
            "storage_ref": storage_ref,
        }).encode()
        task = {
            "http_request": {
                "http_method": tasks_v2.HttpMethod.POST,
                "url": f"{os.environ['SERVER_URL']}/tasks/process-ride-data",
                "headers": {"Content-Type": "application/json"},
                "body": payload,
                "oidc_token": {
                    "service_account_email": os.environ["SERVICE_ACCOUNT_EMAIL"]
                },
            }
        }
        client.create_task(parent=queue, task=task)
        logging.info(f"Enqueued process-ride-data for ride {ride_id}")
    except Exception as e:
        logging.error(f"Failed to enqueue process-ride-data for ride {ride_id}: {e}")


@tasks_bp.route('/notify-new-ride', methods=['POST'])
def notify_new_ride_task():
    data = request.get_json()
    if not data:
        return jsonify({"error": "Missing body"}), 400
    notify_new_ride(data["actor_id"], data["ride_id"])
    return jsonify({"ok": True}), 200


@tasks_bp.route('/process-ride-data', methods=['POST'])
def process_ride_data_task():
    data = request.get_json()
    if not data:
        return jsonify({"error": "Missing body"}), 400

    user_id = data["user_id"]
    ride_id = data["ride_id"]

    if "ride_data" in data:
        ride_data = data["ride_data"]
    else:
        from services.rideDataStorage import load_ride_data, delete_ride_data
        storage_ref = data.get("storage_ref")
        if not storage_ref:
            return jsonify({"error": "Missing ride_data or storage_ref"}), 400
        ride_data = load_ride_data(storage_ref)
        if ride_data is None:
            return jsonify({"error": "Failed to load ride data from storage"}), 500

    try:
        from db.rides.uploadRides import insert_ride_data_rows
        insert_ride_data_rows(ride_id, ride_data)
    except Exception as e:
        logging.error(f"Failed to insert ride_data for ride {ride_id}: {e}")
        return jsonify({"error": str(e)}), 500

    laps_coordinates = {}
    for rd in ride_data:
        lng = rd.get("longitude")
        lat = rd.get("latitude")
        lap = rd.get("lap") or 1
        if lng is not None and lat is not None:
            laps_coordinates.setdefault(lap, []).append([lng, lat])

    enqueue_trail_detection(user_id, ride_id, laps_coordinates)

    if "storage_ref" in data:
        from services.rideDataStorage import delete_ride_data
        delete_ride_data(data["storage_ref"])

    return jsonify({"ok": True}), 200


@tasks_bp.route('/detect-trails-and-segments', methods=['POST'])
def detect_trails():
    data = request.get_json()
    if not data:
        return jsonify({"error": "Missing body"}), 400

    user_id = data["user_id"]
    ride_id = data["ride_id"]
    laps_coordinates = {int(k): v for k, v in data["laps_coordinates"].items()}

    all_detected_trails = []
    unmapped_laps = []

    for lap, coords in laps_coordinates.items():
        if len(coords) < 2:
            continue
        trails = TrailDetectionService.detect_trails_for_ride(coords)
        if trails:
            all_detected_trails.extend(trails)
        else:
            unmapped_laps.append({"lap": lap, "coordinates": coords})

    trail_ids = [t["trail"]["id"] for t in all_detected_trails]

    try:
        upsert_ride_trail_associations(ride_id, trail_ids)
    except Exception as e:
        logging.error(f"Failed to upsert trail associations for ride {ride_id}: {e}")
        return jsonify({"error": str(e)}), 500

    if all_detected_trails:
        try:
            trail_uuid_ids = [uuid.UUID(t["trail"]["id"]) for t in all_detected_trails]
            segments = get_segments_by_trail_ids(db.session, trail_uuid_ids)
            if segments:
                ride_points = get_ride_data_for_ride(db.session, ride_id)
                matches = SegmentDetectionService.detect_segments_for_ride(ride_points, segments)
                for seg_id, start_t, end_t in matches:
                    upsert_segment_ride_best_time(
                        db.session, seg_id, uuid.UUID(user_id), uuid.UUID(ride_id), start_t, end_t
                    )
                logging.info(f"Detected {len(matches)} segment(s) for ride {ride_id}")
        except Exception as e:
            logging.error(f"Segment detection failed for ride {ride_id}: {e}")
            db.session.rollback()

    if unmapped_laps:
        try:
            upsert_ride_unmapped_laps(ride_id, unmapped_laps)
        except Exception as e:
            logging.error(f"Failed to upsert unmapped laps for ride {ride_id}: {e}")
        notify_trails_need_mapping(user_id, ride_id)
    else:
        try:
            reviewed_ids = [str(r) for r in has_trail_review(db.session, trail_ids, user_id)]
            unreviewed = [t for t in all_detected_trails if t["trail"]["id"] not in reviewed_ids]
            if unreviewed:
                trail_names = [t["trail"]["name"] for t in unreviewed]
                notify_trail_review_ready(user_id, ride_id, trail_ids, trail_names)
        except Exception as e:
            logging.error(f"Failed to send trail review notification for ride {ride_id}: {e}")

    return jsonify({"ok": True}), 200
