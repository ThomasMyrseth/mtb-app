# server/auth/token_utils.py
import firebase_admin
from firebase_admin import auth as fb_auth
from firebase_admin import credentials
from flask import request, jsonify
from functools import wraps

cred = credentials.Certificate("./firebaseAdminSDK.json")
firebase_admin.initialize_app(cred)

def requireFirebaseAuth(f):
    @wraps(f)
    def wrapper(*args, **kwargs):
        auth_header = request.headers.get("Authorization", "")
        if not auth_header.startswith("Bearer "):
            print("Missing or invalid Authorization header")
            return jsonify({"msg": "Missing bearer token"}), 401

        id_token = auth_header.split(" ", 1)[1]
        try:
            decoded = fb_auth.verify_id_token(id_token)
        except Exception as e:
            print(f"Token verification failed: {e}")
            return jsonify({"msg": "Invalid/expired token", "error": str(e)}), 401

        # attach identity to the request context
        print(f"Token decoded successfully: {decoded}")
        request.uid = decoded["uid"]
        request.email = decoded["email"]

        return f(*args, **kwargs)
    return wrapper