from typing import Optional
import logging
from supabase import create_client, Client
import os
from dotenv import load_dotenv

load_dotenv()

supabase: Optional[Client] = None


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

#initialise supabase client at import time
get_supabase()