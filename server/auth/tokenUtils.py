import os
from db.createClient import supabase
from flask import request, jsonify
from functools import wraps
from gotrue.errors import AuthApiError


def requireSupabaseAuth(f):
    @wraps(f)
    def wrapper(*args, **kwargs):
        auth_header = request.headers.get("Authorization", "")
        if not auth_header.startswith("Bearer "):
            print("Missing or invalid Authorization header")
            return jsonify({"msg": "Missing bearer token"}), 401

        jwt = auth_header.split(" ", 1)[1]
        try:
            # Validate the JWT on Supabase’s Auth server
            result = supabase.auth.get_user(jwt)
        except AuthApiError as err:
            error_msg = getattr(err, 'message', str(err))
            # If token expired, attempt refresh
            if 'expired' in error_msg.lower():
                refresh_token = request.cookies.get('refresh_token')
                if not refresh_token:
                    return jsonify({"msg": "Missing refresh token"}), 401
                try:
                    data, refresh_error = supabase.auth.refresh_session({"refresh_token": refresh_token})
                except AuthApiError as refresh_err:
                    re_msg = getattr(refresh_err, 'message', str(refresh_err))
                    print(f"Refresh failed: {re_msg}")
                    return jsonify({"msg": "Refresh failed", "error": re_msg}), 401
                if refresh_error:
                    print(f"Refresh error: {refresh_error.message}")
                    return jsonify({"msg": "Refresh failed", "error": refresh_error.message}), 401

                session = data.session
                new_token = session.access_token
                # Retry user validation with new access token
                try:
                    result = supabase.auth.get_user(new_token)
                except AuthApiError as retry_err:
                    retry_msg = getattr(retry_err, 'message', str(retry_err))
                    print(f"Token verification after refresh failed: {retry_msg}")
                    return jsonify({"msg": "Invalid token", "error": retry_msg}), 401

                # Successful refresh & validation: attach user info
                user_data = result.user
                request.uid = user_data.id
                request.email = user_data.email

                # Call the protected view and add rotated tokens to response
                resp = f(*args, **kwargs)
                # Rotate refresh-token cookie
                resp.set_cookie(
                    'refresh_token',
                    session.refresh_token,
                    httponly=True,
                    secure=True,
                    samesite='lax',
                    max_age=session.expires_in * 2
                )
                # Send new access token in header for client to update
                resp.headers['X-New-Access-Token'] = new_token
                return resp

            # Non-expiry errors -> invalid token
            print(f"Token verification failed: {error_msg}")
            return jsonify({"msg": "Invalid or expired token", "error": error_msg}), 401

        # Handle any other errors returned in the result object
        if getattr(result, "error", None):
            err = result.error
            error_msg = getattr(err, 'message', str(err))
            print(f"Token verification failed: {error_msg}")
            return jsonify({
                "msg": "Invalid or expired token",
                "error": error_msg
            }), 401

        user = result.user
        if not user:
            print("No user data found in token result")
            return jsonify({"msg": "Invalid token data"}), 401

        # Attach user info to the request
        request.uid = user.id
        request.email = user.email
        return f(*args, **kwargs)

    return wrapper