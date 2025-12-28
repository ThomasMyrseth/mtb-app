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

from auth.tokenUtils import requireSupabaseAuth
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


@authBP.route('/apple', methods=['POST'])
def appleSignInRoute():

    is_new_user :bool = False
    APPLE_SIGNIN_AUDIENCE = get_apple_audience()

    try:
        data = request.get_json()
        identity_token = data.get("identity_token")
        apple_user_id = data.get("apple_user_id")
        email = data.get("email")
        full_name = data.get("full_name")

        print(f"received apple sign-in request: identity token: {identity_token}, apple_user_id: {apple_user_id}, email: {email}, full_name: {full_name}")

        if not identity_token or not apple_user_id:
            return jsonify({"msg": "Missing identity_token or apple_user_id"}), 400

        # 1. VERIFY APPLE JWT SIGNATURE
        apple_keys_url = "https://appleid.apple.com/auth/keys"

        logger.info(f"Fetching Apple public keys from {apple_keys_url}")

        try:
            session = create_requests_session_with_retry()
            response = session.get(apple_keys_url, timeout=10)
            response.raise_for_status()
            jwks = response.json()
            logger.info("Successfully fetched Apple public keys")
        except requests.exceptions.ConnectionError as conn_err:
            logger.error(f"DNS/Connection error when fetching Apple keys: {conn_err}")
            return jsonify({
                "msg": "Network error: Unable to verify Apple credentials",
                "error": "DNS resolution or connection failed",
                "details": str(conn_err)
            }), 503
        except requests.exceptions.Timeout as timeout_err:
            logger.error(f"Timeout when fetching Apple keys: {timeout_err}")
            return jsonify({
                "msg": "Network timeout: Unable to verify Apple credentials",
                "error": str(timeout_err)
            }), 504
        except requests.exceptions.RequestException as req_err:
            logger.error(f"Request error when fetching Apple keys: {req_err}")
            return jsonify({
                "msg": "Failed to fetch Apple verification keys",
                "error": str(req_err)
            }), 503
        except Exception as fetch_err:
            logger.error(f"Unexpected error fetching Apple keys: {fetch_err}")
            return jsonify({
                "msg": "Unexpected error verifying Apple credentials",
                "error": str(fetch_err)
            }), 500

        try:
            unverified_header = jwt.get_unverified_header(identity_token)
            kid = unverified_header["kid"]

            key = next(k for k in jwks["keys"] if k["kid"] == kid)
            public_key = RSAAlgorithm.from_jwk(key)

            decoded = jwt.decode(
                identity_token,
                public_key,
                algorithms=["RS256"],
                audience=APPLE_SIGNIN_AUDIENCE,
                issuer="https://appleid.apple.com"
            )
            logger.info("Successfully verified Apple JWT signature")
        except jwt.InvalidTokenError as jwt_err:
            logger.error(f"Invalid Apple JWT: {jwt_err}")
            return jsonify({"msg": "Invalid Apple identity token", "error": str(jwt_err)}), 401
        except StopIteration:
            logger.error(f"Key ID {kid} not found in Apple's public keys")
            return jsonify({"msg": "Invalid key ID in Apple token"}), 401
        except Exception as verify_err:
            logger.error(f"Error verifying Apple JWT: {verify_err}")
            return jsonify({"msg": "Failed to verify Apple token", "error": str(verify_err)}), 500

        # Extract the real Apple user ID
        real_apple_sub = decoded["sub"]

        if real_apple_sub != apple_user_id:
            logger.error(f"Apple user ID mismatch: {real_apple_sub} != {apple_user_id}")
            return jsonify({"msg": "Invalid Apple user ID"}), 401

        # 2. CHECK IF USER ALREADY EXISTS IN SUPABASE AUTH
        # Try to find user by apple_user_id using sign_in_with_password
        # Use apple_user_id as both email and password for Apple users
        apple_email = f"{apple_user_id}@appleid.private"

        supabase = get_supabase()

        try:
            # Try to sign in existing user
            response = supabase.auth.sign_in_with_password({
                "email": apple_email,
                "password": apple_user_id
            })
            # User exists - successful login
            is_new_user = False
            print(f"Existing Apple user logged in: {response.user.id}")

        except AuthApiError as auth_err:
            # User doesn't exist - create new account
            is_new_user = True
            print(f"Creating new Apple user with email: {apple_email}")

            response = supabase.auth.sign_up({
                "email": apple_email,
                "password": secrets.token_urlsafe(32),       
                "options": {
                    "data": {
                        "firstname": full_name or "",
                        "lastname": "",
                        "login_provider": "apple",
                        "apple_user_id": apple_user_id,
                        "apple_email": email if email else ""
                    }
                }
            })

            user_id = response.user.id

            try:
                # Store actual email if provided, otherwise use apple private email
                user_email = email if email else apple_email
                insertNewUser(user_id=user_id, email=user_email, firstname=full_name or "Apple User", lastname="")
            except Exception as e:
                logging.error(f"Error inserting new user in DB: {e}")
                return jsonify({"msg": "Error inserting new user", "error": str(e)}), 500
            print(f"New Apple user registered: {user_id}")

        session = response.session
        access_token = session.access_token
        refresh_token = session.refresh_token
        expires_in = session.expires_in

        user = response.user

        # Fetch user profile from database
        try:
            user_profile = getUser(user.id)
            if not user_profile:
                # For new users, profile might not be fully populated yet
                user_profile = {
                    "firstname": full_name or "Apple User",
                    "lastname": "",
                    "nationality": "Antarctica",
                    "profile_image_url": "",
                    "bio": "Riding every single day",
                    "location": "Antarctica"
                }
        except Exception as e:
            logging.error(f"Error retrieving user profile: {e}")
            user_profile = {
                "firstname": full_name or "Apple User",
                "lastname": "",
                "nationality": "Antarctica",
                "profile_image_url": "",
                "bio": "Riding every single day",
                "location": "Antarctica"
            }

        user_dict = {
            "id": user.id,
            "email": user.email,
            **(user_profile or {})
        }


        response_data = {
            "msg": "Apple login successful",
            "user": user_dict,
            "access_token": access_token,
            "refresh_token": refresh_token,
        }

        response_data["is_new_user"] = is_new_user

        print("sending is new user: ", is_new_user)

        # Send response
        resp = make_response(jsonify(response_data), 200)

        resp.set_cookie(
            "refresh_token",
            refresh_token,
            secure=True,
            httponly=True,
            samesite="lax",
            max_age=expires_in * 2
        )

        return resp

    except Exception as e:
        logger.error(f"Apple auth error: {e}", exc_info=True)
        return jsonify({"msg": "Apple authentication failed", "error": str(e)}), 500
    

@authBP.route('/apple/continue', methods=['POST'])
@requireSupabaseAuth
def completeSignupRoute():
    """
    This route is called after a new user registers via Apple Sign In.
    It allows the user to complete their profile by providing additional information.
    """
    data = request.get_json()
    user_id = request.uid
    firstname = data.get("firstname", None)
    lastname = data.get("lastname", None)
    nationality = data.get("nationality", None)
    location = data.get("location", None)
    bio = data.get("bio", None)
    profile_picture = request.files.get("profile_picture", None)

    if not firstname or not lastname:
        return jsonify({"msg": "Missing required fields"}), 400
    
    #first upload the profile picture if provided
    if profile_picture:
        try:
            profile_picture_url = upload_profile_picture(user_id, profile_picture)
        except Exception as e:
            logging.error(f"Error uploading profile picture: {e}")
            return jsonify({"msg": "Error uploading profile picture", "error": str(e)}), 500
        
    #insert the user
    try:
        upsertNewUser(
            user_id=user_id,
            email="",
            firstname=firstname,
            lastname=lastname,
            nationality=nationality,
            location=location,
            bio=bio,
            profile_image_url=profile_picture_url
        )
    except Exception as e:
        logging.error(f"Error upserting new user in DB: {e}")
        return jsonify({"msg": "Error upserting new user", "error": str(e)}), 500
    
    return jsonify({"msg": "Signup completed successfully"}), 200