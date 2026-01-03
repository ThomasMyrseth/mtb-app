import os
import requests
from jose import jwt
from functools import lru_cache
from cachetools import TTLCache, cached

SUPABASE_PROJECT_URL = os.getenv("SUPABASE_PROJECT_URL")
SUPABASE_ISSUER = f"{SUPABASE_PROJECT_URL}/auth/v1"
SUPABASE_AUDIENCE = "authenticated"

JWKS_URL = f"{SUPABASE_PROJECT_URL}/auth/v1/.well-known/jwks.json"


jwks_cache = TTLCache(maxsize=1, ttl=3600)  # 1 hour

@cached(jwks_cache)
def get_jwks():
    resp = requests.get(JWKS_URL, timeout=5)
    resp.raise_for_status()
    return resp.json()["keys"]


def verify_supabase_jwt(token: str) -> dict:
    header = jwt.get_unverified_header(token)
    jwks = get_jwks()
    key = next(k for k in jwks if k["kid"] == header["kid"])

    if key is None:
        raise Exception("Invalid JWT key ID")

    payload = jwt.decode(
        token,
        key,
        algorithms=["RS256"],
        audience=SUPABASE_AUDIENCE,
        issuer=SUPABASE_ISSUER,
    )

    return payload