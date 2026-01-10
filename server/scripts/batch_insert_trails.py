import osmium
from shapely.geometry import LineString
import json
from supabase import Client, create_client
from typing import Optional
import logging
import os
from dotenv import load_dotenv
from gotrue import SyncGoTrueClient

load_dotenv()

# Supabase client
supabase: Optional[Client] = None
SUPABASE_PROJECT_URL = os.getenv("SUPABASE_PROJECT_URL")
SUPABASE_SERVICE_ROLE_KEY = os.getenv("SUPABASE_SERVICE_ROLE_KEY")

def get_supabase() -> Client:
    global supabase
    if supabase is None:
        if not SUPABASE_PROJECT_URL or not SUPABASE_SERVICE_ROLE_KEY:
            logging.error("Supabase env vars not set.")
            raise RuntimeError("Supabase env vars not set.")
        supabase = create_client(SUPABASE_PROJECT_URL, SUPABASE_SERVICE_ROLE_KEY)
    return supabase

# Auth client (optional)
auth: Optional[SyncGoTrueClient] = None
def get_auth_client() -> SyncGoTrueClient:
    global auth
    if auth is None:
        if not SUPABASE_PROJECT_URL or not SUPABASE_SERVICE_ROLE_KEY:
            raise RuntimeError("Supabase env vars not set.")
        auth = SyncGoTrueClient(
            url=f"{SUPABASE_PROJECT_URL}/auth/v1",
            headers={
                "apikey": SUPABASE_SERVICE_ROLE_KEY,
                "Authorization": f"Bearer {SUPABASE_SERVICE_ROLE_KEY}"
            }
        )
    return auth

# Initialize clients
get_auth_client()
get_supabase()

# Config
BATCH_SIZE = 500
OSM_FILE = "Norway_OSM.pbf"
MIN_LENGTH_M = 1000  # Skip trails shorter than 1000 meters

# Only include real MTB trails and hiking paths, skip urban cycleways and paths
VALID_HIGHWAYS = {"track", "path", "bridleway"}
VALID_MTB_TAGS = {"yes", "designated"}  # mtb=yes or mtb=designated
VALID_HIKING_TAGS = {"hiking", "foot"}  # route=hiking or foot=yes

class TrailHandler(osmium.SimpleHandler):
    def __init__(self):
        super().__init__()
        self.buffer = []
        self.total = 0

    def way(self, w):
        tags = w.tags

        # Check if this way is an MTB trail
        is_mtb = tags.get("mtb") in VALID_MTB_TAGS or tags.get("route") == "mtb"

        # Check if this way is a hiking path
        is_hiking = tags.get("route") == "hiking" or tags.get("foot") == "yes"

        # Only continue if it's either MTB or hiking
        if not (is_mtb or is_hiking):
            return

        # Must be a valid highway type
        if tags.get("highway") not in VALID_HIGHWAYS:
            return

        # Get coordinates
        coords = [(n.lon, n.lat) for n in w.nodes if n.location.valid()]
        if len(coords) < 2:
            return

        line = LineString(coords)

        # Skip short trails
        if line.length * 100000 < MIN_LENGTH_M:  # rough conversion to meters
            return

        trail = {
            "name": tags.get("name", ""),
            "description": tags.get("description", ""),
            "difficulty": tags.get("mtb:scale"),
            "style": "mtb" if is_mtb else "hiking",
            "coordinates": coords,  # JSONB array of [lon, lat]
            "geom": f"SRID=4326;{line.wkt}"  # WKT for PostGIS
        }

        self.buffer.append(trail)

        if len(self.buffer) >= BATCH_SIZE:
            self.flush()

    def flush(self):
        if not self.buffer:
            return

        rows = []
        for t in self.buffer:
            rows.append({
                "name": t["name"],
                "description": t["description"],
                "difficulty": t["difficulty"],
                "style": t["style"],
                "coordinates": t["coordinates"],
                "geom": t["geom"],
                "created_by": None
            })

        try:
            res = supabase.table("trails").insert(rows).execute()
            self.total += len(rows)
            print(f"✅ Inserted {self.total} trails so far")
        except Exception as e:
            print(f"❌ Exception inserting batch: {e}")

        self.buffer.clear()


if __name__ == "__main__":
    handler = TrailHandler()
    print(f"🚀 Processing {OSM_FILE}...")
    handler.apply_file(OSM_FILE, locations=True)
    handler.flush()
    print(f"🎉 Done! Total trails inserted: {handler.total}")