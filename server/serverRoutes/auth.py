from flask import request, jsonify, make_response, Blueprint
from flask import request, jsonify
from supabase import AuthApiError
import jwt
import secrets
import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry
from jwt.algorithms import RSAAlgorithm
import logging

from auth.requireSupabaseAuth import requireSupabaseAuth
from db.createClient import get_supabase
from db.user.getUser import getUser
from services.createAppleSigninAudience import APPLE_SIGNIN_AUDIENCE, get_apple_audience

authBP = Blueprint('auth', __name__, url_prefix='/auth')


from db.user.insertNewUser import insertNewUser, upload_profile_picture
from db.user.upsertUser import upsertNewUser

# Configure logger
logger = logging.getLogger(__name__)

def create_requests_session_with_retry():
    """Create a requests session with retry logic for network resilience"""
    session = requests.Session()
    retry_strategy = Retry(
        total=3,
        backoff_factor=1,
        status_forcelist=[429, 500, 502, 503, 504],
        allowed_methods=["GET"]
    )
    adapter = HTTPAdapter(max_retries=retry_strategy)
    session.mount("http://", adapter)
    session.mount("https://", adapter)
    return session

@authBP.route('/register', methods=['POST'])
def registerNewUserRoute():
    print(f"---REGISTER NEW USER---")
    data = request.get_json()
    email = data.get("email")
    password = data.get("password")
    firstname = data.get("firstname")
    lastname = data.get("lastname")
    nationality = data.get("nationality")

    if not email or not password or not firstname or not lastname:
        return jsonify({"msg": "Missing required fields"}), 400

    #capitakize first letter of firstname and lastname
    firstname = firstname.capitalize()
    lastname = lastname.capitalize()

    supabase = get_supabase()

    # Sign up with Supabase Auth
    try:
        response = supabase.auth.sign_up({
            "email": email,
            "password": password,
            "options": {
                "data": {
                    "firstname": firstname,
                    "lastname": lastname,
                    "nationality": nationality or ""
                }
            }
        })
    except AuthApiError as err:
        return jsonify({"msg": "Registration failed", "error": err.error_description}), 400
    except Exception as e:
        logging.error(f"Error signing up user: {e}")
        return jsonify({"msg": "Error during sign up", "error": str(e)}), 500

    # Extract user and session from AuthResponse
    user = response.user
    session = response.session
    # Supabase returns session=None when email confirmation is required
    access_token = session.access_token if session else None
    refresh_token = session.refresh_token if session else None
    expires_in = session.expires_in if session else None

    user_id = user.id

    # Insert user profile into database
    try:
        db_response = insertNewUser(user_id, email, firstname, lastname, nationality or "BANANA COUNTRY")
        print(f"Response from insertNewUser: {db_response}")
        if getattr(db_response, "error", None):
            logging.error(f"Error inserting new user in DB: {db_response.error}")
            return jsonify({"msg": "Error inserting new user", "error": db_response.error}), 500
    except Exception as e:
        logging.error(f"Error inserting new user in DB: {e}")
        return jsonify({"msg": "Error inserting new user", "error": str(e)}), 500

    # Serialize Supabase user to JSON-serializable dict
    user_dict = {
        "id": user.id,
        "email": user.email,
        **(user.user_metadata or {})
    }
    # Build JSON payload without refresh_token
    payload = {
        "msg": "User registered successfully",
        "user": user_dict,
        "access_token": access_token,
        "refresh_token": refresh_token
    }
    # Create response and set refresh_token cookie
    resp = make_response(jsonify(payload), 200)
    resp.set_cookie(
        "refresh_token",
        refresh_token or "",
        httponly=True,
        secure=True,
        samesite="lax",
        max_age=expires_in * 2 if expires_in else None
    )
    return resp


@authBP.route('/refresh', methods=['POST'])
def refreshTokenRoute():
    refresh_token = request.cookies.get('refresh_token') or request.headers.get('X-Refresh-Token')
    if not refresh_token:
        return jsonify({"msg": "Missing refresh token"}), 401
    
    supabase = get_supabase()

    try:
        refresh_result = supabase.auth.refresh_session(refresh_token)
        
        if isinstance(refresh_result, tuple):
            data, refresh_error = refresh_result
            if refresh_error:
                error_msg = getattr(refresh_error, 'message', str(refresh_error))
                return jsonify({"msg": "Refresh failed", "error": error_msg}), 401
        else:
            data = refresh_result
        
        if not data or not hasattr(data, 'session') or not data.session:
            return jsonify({"msg": "Refresh failed - no session data"}), 401
        
        session = data.session
        new_access_token = session.access_token
        new_refresh_token = session.refresh_token
        expires_in = session.expires_in
        
        payload = {
            "msg": "Token refreshed successfully",
            "access_token": new_access_token,
            "refresh_token": new_refresh_token
        }
        
        resp = make_response(jsonify(payload), 200)
        resp.set_cookie(
            "refresh_token",
            new_refresh_token,
            httponly=True,
            secure=True,
            samesite="lax",
            max_age=expires_in * 2 if expires_in else None
        )
        return resp
        
    except AuthApiError as err:
        error_msg = getattr(err, 'message', str(err))
        return jsonify({"msg": "Refresh failed", "error": error_msg}), 401
    except Exception as e:
        return jsonify({"msg": "Token refresh failed", "error": str(e)}), 500


@authBP.route('/login', methods=['POST'])
def loginRoute():
    data = request.get_json()
    email = data.get("email")
    password = data.get("password")
    if not email or not password:
        return jsonify({"msg": "Email and password required"}), 400
    
    supabase = get_supabase()

    # Sign in with Supabase Auth
    try:
        response = supabase.auth.sign_in_with_password({
            "email": email,
            "password": password,
        })
    except AuthApiError as err:
        logging.error(f"Login failed: {err}")
        return jsonify({"msg": "Login failed", "error": err.error_description}), 401
    except Exception as e:
        logging.error(f"Error during login: {e}")
        return jsonify({"msg": "Error during login", "error": str(e)}), 500

    # Extract user and session from AuthResponse
    user = response.user
    session = response.session
    # Session may be None if confirmation is required
    access_token = session.access_token if session else None
    refresh_token = session.refresh_token if session else None
    expires_in = session.expires_in if session else None

    print(f"acces token: {access_token}, refreshtoken: {refresh_token}, expires in: {expires_in}")

    #now get the user profile from the database
    try:
        user_profile = getUser(user.id)
        if not user_profile:
            return jsonify({"msg": "User not found"}), 404
    except Exception as e:
        logging.error(f"Error retrieving user profile: {e}")
        return jsonify({"msg": "Error retrieving user profile", "error": str(e)}), 500

    # Serialize Supabase user to JSON-serializable dict
    user_dict = {
        "id": user.id,
        "email": user.email,
        **(user_profile or {})
    }

    # Build JSON payload without refresh_token
    payload = {
        "msg": "Logged in successfully",
        "user": user_dict,
        "access_token": access_token,
        "refresh_token": refresh_token
    }
    # Create response and set refresh_token cookie
    resp = make_response(jsonify(payload), 200)
    resp.set_cookie(
        "refresh_token",
        refresh_token or "",
        httponly=True,
        secure=True,
        samesite="lax",
        max_age=expires_in * 2 if expires_in else None
    )
    return resp


#used for logging in or signing up ONCE with apple signin, when they open the app forthe first time
from services.appleSignIn import verify_apple_token, get_or_create_user, issue_supabase_session
@authBP.route("/apple", methods=["POST"])
def apple_auth():
    token = request.json["identityToken"]
    email = request.json.get("email", None)

    payload = verify_apple_token(token)
    apple_sub = payload["sub"]

    user_id, is_new_user = get_or_create_user(apple_sub, email)
    session = issue_supabase_session(user_id)

    # Add is_new_user flag to response
    session["is_new_user"] = is_new_user

    return jsonify(session), 200