from supabase import create_client, Client
import os
import dotenv

dotenv.load_dotenv()


SUPABASE_URL = os.getenv("SUPABASE_PROJECT_URL", None) 
SUPABASE_KEY = os.getenv("SUPABASE_SERVICE_ROLE_KEY", None)

if not SUPABASE_URL or not SUPABASE_KEY:
    print("Supabase URL or Key not found in environment variables.")
    raise ValueError("Supabase URL or Key not found in environment variables.")

supabase: Client = create_client(SUPABASE_URL, SUPABASE_KEY)