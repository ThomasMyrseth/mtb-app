from typing import Optional
import logging
from supabase import create_client, Client
import os
from dotenv import load_dotenv
from gotrue import SyncGoTrueClient


load_dotenv()

supabase: Optional[Client] = None

SUPABASE_PROJECT_URL = os.getenv("SUPABASE_PROJECT_URL")
SUPABASE_SERVICE_ROLE_KEY = os.getenv("SUPABASE_SERVICE_ROLE_KEY")


def get_supabase() -> Client:
    global supabase

    if supabase is None:
        SUPABASE_URL = os.getenv("SUPABASE_PROJECT_URL")
        SUPABASE_KEY = os.getenv("SUPABASE_SERVICE_ROLE_KEY")

        if not SUPABASE_URL or not SUPABASE_KEY:
            logging.error(f"Supabase env vars not set. SUPABASE_PROJECT_URL: {SUPABASE_URL}, SUPABASE_SERVICE_ROLE_KEY: {'set' if SUPABASE_KEY else 'not set'}")
            raise RuntimeError(f"Supabase env vars not set. SUPABASE_PROJECT_URL: {SUPABASE_URL}, SUPABASE_SERVICE_ROLE_KEY: {'set' if SUPABASE_KEY else 'not set'}")

        supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

    return supabase


auth: Optional[SyncGoTrueClient] = None

def get_auth_client() -> SyncGoTrueClient:
    global auth

    if auth is None:
        SUPABASE_PROJECT_URL = os.getenv("SUPABASE_PROJECT_URL")
        SUPABASE_SERVICE_ROLE_KEY = os.getenv("SUPABASE_SERVICE_ROLE_KEY")

        if not SUPABASE_PROJECT_URL or not SUPABASE_SERVICE_ROLE_KEY:
            logging.error(f"Supabase env vars not set. SUPABASE_PROJECT_URL: {SUPABASE_PROJECT_URL}, SUPABASE_SERVICE_ROLE_KEY: {'set' if SUPABASE_SERVICE_ROLE_KEY else 'not set'}")
            raise RuntimeError(f"Supabase env vars not set. SUPABASE_PROJECT_URL: {SUPABASE_PROJECT_URL}, SUPABASE_SERVICE_ROLE_KEY: {'set' if SUPABASE_SERVICE_ROLE_KEY else 'not set'}")

        auth = SyncGoTrueClient(
            url=f"{SUPABASE_PROJECT_URL}/auth/v1",
            headers = {
                "apikey": SUPABASE_SERVICE_ROLE_KEY,
                "Authorization": f"Bearer {SUPABASE_SERVICE_ROLE_KEY}"
            }
        )
    return auth

#initialise auth client at import time
get_auth_client()
#initialise supabase client at import time
get_supabase()