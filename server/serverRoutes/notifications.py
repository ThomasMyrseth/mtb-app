from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from db.createClient import get_supabase

notifications_bp = Blueprint('notifications', __name__, url_prefix='/notifications')

supabase = get_supabase()

@notifications_bp.route('/register-token', methods=['POST'])
@jwt_required() 
def register_token():
    user_email = get_jwt_identity()
    data = request.json
    token = data.get('token')
    
    if not token:
        return jsonify({"error": "Token is required"}), 400
        
    try:
        supabase.table("user_push_tokens").upsert({
            "user_email": user_email,
            "token": token
        }, on_conflict="token").execute()
        
        return jsonify({"message": "Token registered successfully"}), 200
    except Exception as e:
        print("Error registering token:", e)
        return jsonify({"error": "Failed to register token"}), 500

@notifications_bp.route('/test-push', methods=['POST'])
def test_push():
    from services.notificationService import send_push_notification
    data = request.json
    email = data.get('email')
    title = data.get('title', 'Test Notification')
    body = data.get('body', 'This is a test push notification.')
    
    if not email:
        return jsonify({"error": "Email is required"}), 400
        
    try:
        success = send_push_notification(email, title, body, {"type": "test"})
        if success:
            print(f"Push notification sent successfully to {email}")
            return jsonify({"message": f"Push notification sent successfully to {email}"}), 200
        else:
            print(f"Failed to send push notification to {email} (check server logs)")
            return jsonify({"error": f"Failed to send push notification to {email} (check server logs)"}), 500
    except Exception as e:
        print("Error sending push notification:", e)
        return jsonify({"error": "Failed to send push notification"}), 500
