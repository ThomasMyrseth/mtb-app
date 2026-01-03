import logging
from functools import wraps
from flask import request, jsonify, g
from auth.supabase_jwt import verify_supabase_jwt


def requireSupabaseAuth(f):
    @wraps(f)
    def wrapper(*args, **kwargs):
        auth_header = request.headers.get("Authorization")

        if not auth_header or not auth_header.startswith("Bearer "):
            print("Missing or invalid Authorization header")
            return jsonify({"msg": "Missing bearer token"}), 401

        token = auth_header.split(" ", 1)[1]
        
        try:
            payload = verify_supabase_jwt(token)
        except Exception as e:
            logging.warning(f"JWT verification failed: {str(e)}")
            return jsonify({"msg": "Invalid or expired token"}), 401

        # Attach user info to request object
        request.uid = payload["sub"]
        request.email = payload.get("email", None)
        request.role = payload.get("role", None) # e.g., "authenticated"

        return f(*args, **kwargs)

    return wrapper