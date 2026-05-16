import logging
import traceback
from flask import Blueprint, request, jsonify
from auth.requireSupabaseAuth import requireSupabaseAuth
from db.database import db
from db.notifications.queries import upsert_push_token
from services.notificationService import send_push_notification


notifications_bp = Blueprint('notifications', __name__, url_prefix='/notifications')

@notifications_bp.route('/register-token', methods=['POST'])
@requireSupabaseAuth
def register_token():
    user_id = getattr(request, 'uid', None)
    user_email = getattr(request, 'email', '')
    token = (request.json or {}).get('token')

    if not token or not user_id:
        return jsonify({"error": "Token and authenticated user are required"}), 400

    try:
        upsert_push_token(db.session, user_id, user_email or '', token)
        return jsonify({"message": "Token registered successfully"}), 200
    except Exception as e:
        db.session.rollback()
        logging.error(f"[notifications.py] Error details: {e}", exc_info=True)
        print(f"🔴 [notifications.py] CRITICAL ERROR:")
        traceback.print_exc()
        print("Error registering token:", e)
        return jsonify({"error": "Failed to register token"}), 500

@notifications_bp.route('/test-push', methods=['POST'])
def test_push():
    print("--- [TEST-PUSH] Endpoint hit! ---")
    data = request.json or {}
    print(f"[TEST-PUSH] Received data: {data}")
    user_id = data.get('user_id')
    title = data.get('title', 'Test Notification')
    body = data.get('body', 'This is a test push notification.')

    if not user_id:
        print("[TEST-PUSH] Error: missing user_id in request payload")
        return jsonify({"error": "user_id is required"}), 400

    print(f"[TEST-PUSH] Attempting to send push notification to user_id: {user_id}")
    print(f"[TEST-PUSH] Title: '{title}' | Body: '{body}'")

    try:
        success = send_push_notification(user_id, title, body, {"type": "test"})
        print(f"[TEST-PUSH] send_push_notification returned: {success}")

        if success:
            print(f"[TEST-PUSH] SUCCESS for user_id: {user_id}")
            return jsonify({"message": f"Push notification sent successfully to {user_id}"}), 200
        else:
            print(f"[TEST-PUSH] FAILED for user_id: {user_id} (check notificationService error prints)")
            return jsonify({"error": f"Failed to send push notification to {user_id} (check server logs)"}), 500
    except Exception as e:
        logging.error(f"[notifications.py] Error details: {e}", exc_info=True)
        print(f"🔴 [notifications.py] CRITICAL ERROR:")
        traceback.print_exc()
        print(f"[TEST-PUSH] EXCEPTION encountered while sending push notification:")
        traceback.print_exc()
        return jsonify({"error": "Failed to send push notification", "details": str(e)}), 500
