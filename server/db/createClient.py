from supabase import create_client, Client
import os
import dotenv

dotenv.load_dotenv()


SUPABASE_URL = os.getenv("SUPABASE_PROJECT_URL", "https://your-project.supabase.co") 
SUPABASE_KEY = os.getenv("SUPABASE_SERVICE_ROLE_KEY", "your-service-role-key")
supabase: Client = create_client(SUPABASE_URL, SUPABASE_KEY)