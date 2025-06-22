import email
from flask import request, jsonify, Blueprint
from flask_jwt_extended import create_access_token
from flask import request, jsonify
from flask_jwt_extended import create_access_token
import requests
from jose import jwt as jose_jwt
import os

authBP = Blueprint('auth', __name__, url_prefix='/auth')




@authBP.route("/login", methods=["POST"])
def login():
    data = request.json
    # Authenticate user from DB
    if data["email"] == "test@example.com" and data["password"] == "test":
        token = create_access_token(identity=data["email"])
        return jsonify(access_token=token)
    return jsonify({"msg": "Bad credentials"}), 401

@authBP.route("/google", methods=["POST"])
def google_login():
    GOOGLE_CLIENT_ID= os.getenv("GOOGLE_CLIENT_ID")

    token = request.json.get("id_token")
    # Validate token with Google
    from google.oauth2 import id_token
    from google.auth.transport import requests as grequests
    try:
        idinfo = id_token.verify_oauth2_token(token, grequests.Request(), GOOGLE_CLIENT_ID)
        user_email = idinfo["email"]
        userName = idinfo.get("name", "Unknown User")
        access_token = create_access_token(identity=user_email)
        return jsonify({"access_token": access_token, "email": user_email, "name": userName}), 200
    except Exception as e:
        return jsonify({"msg": f"Invalid token: {e}"}), 400


@authBP.route("/apple", methods=["POST"])
def apple_login():
    """Exchange Apple identity token from the mobile client for our own JWT."""
    token = request.json.get("id_token")
    if not token:
        return jsonify({"msg": "id_token missing"}), 400

    try:
        # Fetch Apple's public signing keys
        apple_keys = requests.get("https://appleid.apple.com/auth/keys").json()["keys"]
        header = jose_jwt.get_unverified_header(token)
        signing_key = next(k for k in apple_keys if k["kid"] == header["kid"])

        # Verify the identity token
        payload = jose_jwt.decode(
            token,
            signing_key,
            algorithms=[header["alg"]],
            audience=APPLE_SERVICE_ID,
            issuer="https://appleid.apple.com",
        )

        user_email = payload.get("email")
        access_token = create_access_token(identity=user_email)
        return jsonify(access_token=access_token)
    except Exception:
        return jsonify({"msg": "Invalid token"}), 400