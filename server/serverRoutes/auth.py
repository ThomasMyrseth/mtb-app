from flask import request, jsonify, Blueprint
from flask_jwt_extended import create_access_token
from flask import request, jsonify
from flask_jwt_extended import create_access_token
from authlib.integrations.flask_client import OAuth
import requests
from jose import jwt as jose_jwt
import os
from app import app

authBP = Blueprint('auth', __name__, url_prefix='/auth')

GOOGLE_CLIENT_ID = os.getenv("GOOGLE_CLIENT_ID")
GOOGLE_CLIENT_SECRET = os.getenv("GOOGLE_CLIENT_SECRET")
APPLE_SERVICE_ID = os.getenv("APPLE_SERVICE_ID")
APPLE_CLIENT_SECRET = os.getenv("APPLE_CLIENT_SECRET")

oauth = OAuth(app)
# OAuth configuration
oauth.register(
    name='google',
    client_id=GOOGLE_CLIENT_ID,
    client_secret=GOOGLE_CLIENT_SECRET,
    access_token_url='https://oauth2.googleapis.com/token',
    authorize_url='https://accounts.google.com/o/oauth2/auth',
    client_kwargs={'scope': 'openid email profile'},
)

oauth.register(
    name='apple',
    client_id=APPLE_SERVICE_ID,
    client_secret=APPLE_CLIENT_SECRET,  # Signed JWT created with your Apple key
    authorize_url='https://appleid.apple.com/auth/authorize',
    access_token_url='https://appleid.apple.com/auth/token',
    client_kwargs={
        'scope': 'name email',
        'response_mode': 'form_post'
    },
)




@app.route("/login", methods=["POST"])
def login():
    data = request.json
    # Authenticate user from DB
    if data["email"] == "test@example.com" and data["password"] == "test":
        token = create_access_token(identity=data["email"])
        return jsonify(access_token=token)
    return jsonify({"msg": "Bad credentials"}), 401

@app.route("/google", methods=["POST"])
def google_login():
    token = request.json.get("id_token")
    # Validate token with Google
    from google.oauth2 import id_token
    from google.auth.transport import requests as grequests
    try:
        idinfo = id_token.verify_oauth2_token(token, grequests.Request(), "YOUR_GOOGLE_CLIENT_ID")
        user_email = idinfo["email"]
        access_token = create_access_token(identity=user_email)
        return jsonify(access_token=access_token)
    except Exception as e:
        return jsonify({"msg": f"Invalid token: {e}"}), 400


@app.route("/apple", methods=["POST"])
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