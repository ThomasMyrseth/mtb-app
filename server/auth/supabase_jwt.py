import os
import requests
from jose import jwt
from functools import lru_cache

SUPABASE_PROJECT_URL = os.getenv("SUPABASE_PROJECT_URL")
SUPABASE_ISSUER = f"{SUPABASE_PROJECT_URL}/auth/v1"
SUPABASE_AUDIENCE = "authenticated"

JWKS_URL = f"{SUPABASE_PROJECT_URL}/auth/v1/.well-known/jwks.json"


@lru_cache
def get_jwks():
    return requests.get(JWKS_URL).json()["keys"]


def verify_supabase_jwt(token: str) -> dict:
    header = jwt.get_unverified_header(token)
    jwks = get_jwks()
    key = next(k for k in jwks if k["kid"] == header["kid"])

    payload = jwt.decode(
        token,
        key,
        algorithms=["RS256"],
        audience=SUPABASE_AUDIENCE,
        issuer=SUPABASE_ISSUER,
    )

    return payload