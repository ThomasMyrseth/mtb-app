import requests
from jose import jwt
import os
import logging
from sqlalchemy import select

from db.createClient import get_supabase, get_auth_client
from db.database import db
from db.user.database import User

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
example payload:

{
  "sub": "000123.abc.def",
  "email": "user@icloud.com",
  "email_verified": "true"
}
"""


def get_or_create_user(apple_sub, email=None):
    user = db.session.execute(
        select(User).where(User.apple_sub == apple_sub)
    ).scalar_one_or_none()

    print(f"Apple Sign-In: looking for user with apple_sub {apple_sub}, found: {user}")

    if user is not None:
        return user.id, False

    if email is None:
        logging.warning(f"Apple Sign-In: No email provided for new user with apple_sub {apple_sub}")
        email = f"TEMPORARY_EMAIL___{apple_sub}@apple.com"  # TEMPORARY WORKAROUND - REMOVE LATER (!!!)

    # Supabase Auth user creation must go through the Auth API
    supabase = get_supabase()
    auth_user = supabase.auth.admin.create_user({
        "email": email,
        "email_confirm": True,
        "user_metadata": {
            "provider": "apple",
            "apple_sub": apple_sub
        }
    })

    new_user = User(
        id=auth_user.user.id,
        email=email,
        firstname="",
        lastname="",
        bio="",
        nationality="",
        location=""
    )
    db.session.add(new_user)
    db.session.commit()

    return new_user.id, True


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

    session = auth.sign_in_with_id(user_id)

    return {
        "access_token": session.session.access_token,
        "refresh_token": session.session.refresh_token,
        "expires_in": session.session.expires_in
    }
