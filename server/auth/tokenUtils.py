import logging
from flask import request, jsonify, make_response
from functools import wraps
from gotrue.errors import AuthApiError
from db.createClient import get_supabase


def requireSupabaseAuth(f):

    supabase = get_supabase()
    
    @wraps(f)
    def wrapper(*args, **kwargs):
        auth_header = request.headers.get("Authorization", "")
        if not auth_header.startswith("Bearer "):
            logging.warning("Missing or invalid Authorization header")
            return jsonify({"msg": "Missing bearer token"}), 401

        jwt = auth_header.split(" ", 1)[1]
        
        def validate_token(token):
            """Helper function to validate a token"""
            try:
                result = supabase.auth.get_user(token)
                return result, None
            except AuthApiError as err:
                return None, err

        # Try to validate the current token
        result, auth_error = validate_token(jwt)
        
        if auth_error:
            error_msg = getattr(auth_error, 'message', str(auth_error))
            logging.warning(f"Token validation failed: {error_msg}, trying to refresh")
            
            # If token expired, attempt refresh
            if 'expired' in error_msg.lower():
                refresh_token = request.cookies.get('refresh_token') or request.headers.get('X-Refresh-Token')
                if not refresh_token:
                    logging.warning("Missing refresh token for expired access token")
                    return jsonify({"msg": "Token expired and no refresh token provided"}), 401
                
                try:
                    # Refresh the session
                    refresh_result = supabase.auth.refresh_session(refresh_token)
                    
                    # Handle different return formats from supabase.auth.refresh_session
                    if isinstance(refresh_result, tuple):
                        # If it returns (data, error) tuple
                        data, refresh_error = refresh_result
                        if refresh_error:
                            error_msg = getattr(refresh_error, 'message', str(refresh_error))
                            logging.warning(f"Refresh failed: {error_msg}")
                            return jsonify({"msg": "Refresh failed", "error": error_msg}), 401
                    else:
                        # If it returns just the data object
                        data = refresh_result
                    
                    if not data or not hasattr(data, 'session') or not data.session:
                        logging.warning("Refresh returned no session data")
                        return jsonify({"msg": "Refresh failed - no session data"}), 401
                    
                    session = data.session
                    new_access_token = session.access_token
                    new_refresh_token = session.refresh_token
                    
                    # Validate the new access token
                    retry_result, retry_error = validate_token(new_access_token)
                    if retry_error:
                        retry_msg = getattr(retry_error, 'message', str(retry_error))
                        logging.warning(f"New token validation failed: {retry_msg}")
                        return jsonify({"msg": "Refreshed token invalid", "error": retry_msg}), 401
                    
                    # Success! Set user info and call the protected function
                    user_data = retry_result.user
                    request.uid = user_data.id
                    request.email = user_data.email
                    
                    # Call the protected view
                    response = make_response(f(*args, **kwargs))
                    
                    # Set new tokens in response
                    response.set_cookie(
                        'refresh_token',
                        new_refresh_token,
                        httponly=True,
                        secure=True,
                        samesite='lax',
                        max_age=60 * 60 * 24 * 7  # 7 days
                    )
                    response.headers['X-New-Access-Token'] = new_access_token
                    response.headers['X-New-Refresh-Token'] = new_refresh_token
                    
                    return response
                    
                except AuthApiError as refresh_err:
                    refresh_msg = getattr(refresh_err, 'message', str(refresh_err))
                    logging.warning(f"Refresh session failed: {refresh_msg}")
                    return jsonify({"msg": "Refresh failed", "error": refresh_msg}), 401
                except Exception as e:
                    logging.error(f"Unexpected error during token refresh: {str(e)}")
                    return jsonify({"msg": "Token refresh failed", "error": str(e)}), 401
            
            # Non-expiry auth errors
            return jsonify({"msg": "Invalid token", "error": error_msg}), 401

        # Token is valid, check for user data
        if not result or not hasattr(result, 'user') or not result.user:
            logging.warning("Valid token but no user data found")
            return jsonify({"msg": "Invalid token data"}), 401

        # Success! Attach user info and proceed
        user = result.user
        request.uid = user.id
        request.email = user.email
        
        return f(*args, **kwargs)

    return wrapper