from typing import Any, Dict
from wsgiref import headers
import requests
from jose import jwt
import os
from db.createClient import get_supabase, get_auth_client
import logging

APPLE_ISSUER = "https://appleid.apple.com"
APPLE_AUDIENCE = os.getenv("APPLE_SIGNIN_AUDIENCE")

def verify_apple_token(identity_token: str) -> dict:
    keys = requests.get(
        "https://appleid.apple.com/auth/keys"
    ).json()["keys"]

    header = jwt.get_unverified_header(identity_token)
    key = next(k for k in keys if k["kid"] == header["kid"])

    payload = jwt.decode(
        identity_token,
        key,
        audience=APPLE_AUDIENCE,
        issuer=APPLE_ISSUER,
        algorithms=["RS256"]
    )

    return payload

""""
example paylod:

{
  "sub": "000123.abc.def",
  "email": "user@icloud.com",
  "email_verified": "true"
}
"""


def get_or_create_user(apple_sub, email=None):
    supabase = get_supabase()

    # Check if user exists in the public.users table
    users = supabase.table('users').select('apple_sub, id').eq('apple_sub', apple_sub).execute()

    print(f"Apple Sign-In: looking for user with apple_sub {apple_sub}, found: {users}")

    # User already exists - returning user
    if users and users.data:
        return users.data.id, False

    # User doesn't exist, but email is none - throw error
    if email is None:
        logging.warning(f"Apple Sign-In: No email provided for new user with apple_sub {apple_sub}")
        # raise ValueError("Email is required for new Apple Sign-UP user")
        email = f"TEMPORARY_EMAIL___{apple_sub}@apple.com" # TEMPORARY WORKAROUND - REMOVE LATER (!!!)

    # Make new user
    user = supabase.auth.admin.create_user({
        "email": email,
        "email_confirm": True,
        "user_metadata": {
            "provider": "apple",
            "apple_sub": apple_sub
        }
    })

    # Insert minimal profile - empty until they complete signup
    supabase.table("users").insert({
        "id": user.user.id,
        "email": email,
        "firstname": "",
        "lastname": "",
        "bio": "",
        "nationality": "",
        "location": ""
    }).execute()

    return user.user.id, True




def issue_supabase_session(user_id):
    """
    Issues a Supabase session for a user via admin API

    Returns:
    {
        "access_token": "...",
        "refresh_token": "...",
        "expires_in": 3600
    }
    """
    auth = get_auth_client()

    # Generate access token for the user
    session = auth.sign_in_with_id(user_id)


    return {
        "access_token": session.session.access_token,
        "refresh_token": session.session.refresh_token,
        "expires_in": session.session.expires_in
    }
