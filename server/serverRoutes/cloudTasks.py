import json
import logging
import os
import threading

import requests
from flask import Blueprint, jsonify, request

from db.database import db
from db.rides.uploadRides import upsert_ride_trail_associations, upsert_ride_unmapped_laps
from db.trails.trailReviews import has_trail_review
from services.notificationService import notify_trail_review_ready, notify_trails_need_mapping
from services.trailDetectionService import TrailDetectionService

tasks_bp = Blueprint('tasks', __name__, url_prefix='/tasks')

_QUEUE = "trail-detection"
_LOCATION = "europe-west3"
_IS_DEV = os.environ.get("FLASK_ENV") == "dev"


def _call_detect_endpoint_directly(user_id: str, ride_id: str, laps_coordinates: dict) -> None:
    server_url = os.environ.get("SERVER_URL", "http://localhost:8080")
    try:
        requests.post(
            f"{server_url}/tasks/detect-trails",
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
                "url": f"{os.environ['SERVER_URL']}/tasks/detect-trails",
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


@tasks_bp.route('/detect-trails', methods=['POST'])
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
