from dotenv import load_dotenv
import os
import requests
from jose import jwt
from functools import lru_cache
from cachetools import TTLCache, cached

load_dotenv()

SUPABASE_PROJECT_URL = os.getenv("SUPABASE_PROJECT_URL", None)
SUPABASE_ISSUER = f"{SUPABASE_PROJECT_URL}/auth/v1"
SUPABASE_AUDIENCE = "authenticated"
SUPABASE_JWT_SECRET = os.getenv("SUPABASE_JWT_SECRET", None)
JWKS_URL = f"{SUPABASE_PROJECT_URL}/auth/v1/.well-known/jwks.json"


jwks_cache = TTLCache(maxsize=1, ttl=3600)  # 1 hour

@cached(jwks_cache)
def get_jwks():
    resp = requests.get(JWKS_URL, timeout=5)
    resp.raise_for_status()
    return resp.json()["keys"]


def verify_supabase_jwt(token: str) -> dict:

    if not SUPABASE_PROJECT_URL:
        raise ValueError("SUPABASE_PROJECT_URL environment variable is not set.")

    header = jwt.get_unverified_header(token)
    alg = header.get("alg", "RS256")

    if alg == "HS256":
        if not SUPABASE_JWT_SECRET:
            raise ValueError("SUPABASE_JWT_SECRET environment variable is not set.")
        key = SUPABASE_JWT_SECRET
    else:
        kid = header.get("kid")
        keys = get_jwks()
        key = next((k for k in keys if k.get("kid") == kid), keys[0])

    payload = jwt.decode(
        token,
        key,
        algorithms=[alg],
        audience=SUPABASE_AUDIENCE,
        issuer=SUPABASE_ISSUER,
    )

    return payload