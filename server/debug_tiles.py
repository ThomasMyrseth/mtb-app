
import os
import sys
from dotenv import load_dotenv

# Load env from .env file
load_dotenv('.env')

try:
    from supabase import create_client, Client
except ImportError:
    print("supabase library not found. Please install it.")
    sys.exit(1)

url: str = os.environ.get("SUPABASE_URL")
key: str = os.environ.get("SUPABASE_KEY")

if not url or not key:
    print("SUPABASE_URL or SUPABASE_KEY not found in environment.")
    sys.exit(1)

supabase: Client = create_client(url, key)

def check_table_geometry(table_name):
    print(f"Checking table: {table_name}")
    try:
        # Get total count
        res = supabase.table(table_name).select("id", count="exact").execute()
        total = res.count
        print(f"Total rows in {table_name}: {total}")
        
        if total == 0:
            return

        # Check for NULL geom_z10
        # Note: We can't easily check for NULL geometry via standard PostgREST if the column is hidden/computed, 
        # but if it's a real column, we can filter.
        # However, we can use a custom RPC or just try to select it.
        
        # Let's try to fetch a few rows and inspect
        res = supabase.table(table_name).select("*").limit(5).execute()
        data = res.data
        if not data:
            print(f"No data returned from {table_name}")
            return
            
        print(f"Sample row keys: {list(data[0].keys())}")
        
        # Check if geom_z10 is in keys (PostgREST might filter it out if it is not in the schema cache or type is not supported)
        if 'geom_z10' in data[0]:
             print(f"geom_z10 value for first row: {data[0]['geom_z10']}")
        else:
             print("geom_z10 column not present in API response (might need casting or is NULL)")

    except Exception as e:
        print(f"Error checking {table_name}: {e}")

if __name__ == "__main__":
    check_table_geometry('trails')
    check_table_geometry('ride') # User calls it 'ride' in schema, snippet said 'FROM ride r'
