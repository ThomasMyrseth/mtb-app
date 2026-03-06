import osmium
from shapely.geometry import LineString
from pyproj import Geod
from supabase import Client, create_client
from typing import Optional
import logging
import os
from dotenv import load_dotenv

load_dotenv()

import time

# Config
BATCH_SIZE = 500
OSM_FILE = "europe-trails-filtered.osm.pbf"  # Filtered file containing only trails
MIN_LENGTH_M = 2000

# Accurate distance calculation
geod = Geod(ellps="WGS84")

# Supabase client
supabase: Optional[Client] = None
SUPABASE_PROJECT_URL = os.getenv("SUPABASE_PROJECT_URL")
SUPABASE_SERVICE_ROLE_KEY = os.getenv("SUPABASE_SERVICE_ROLE_KEY")


def get_supabase() -> Client:
    global supabase
    if supabase is None:
        if not SUPABASE_PROJECT_URL or not SUPABASE_SERVICE_ROLE_KEY:
            raise RuntimeError("Supabase env vars not set.")
        supabase = create_client(SUPABASE_PROJECT_URL, SUPABASE_SERVICE_ROLE_KEY)
    return supabase


get_supabase()

# ---------------------------------------------------------------------------
# TAG CLASSIFICATION
# ---------------------------------------------------------------------------
# Base highway types that can be trails (skip residential, motorway, etc.)
TRAIL_HIGHWAYS = {"track", "path", "bridleway", "footway", "cycleway"}

# MTB difficulty scales — if any of these exist, it's definitely an MTB trail
MTB_INDICATOR_TAGS = {"mtb:scale", "mtb:scale:imba", "mtb:scale:uphill", "mtb:type"}

# Surfaces that suggest off-road (skip paved cycleways)
OFFROAD_SURFACES = {
    "unpaved", "gravel", "dirt", "ground", "earth", "mud", "sand",
    "grass", "wood", "rock", "pebblestone", "fine_gravel",
    "compacted", "woodchips", None  # None = no surface tag = likely offroad
}

# Surfaces that are definitely NOT trails
PAVED_SURFACES = {
    "asphalt", "concrete", "paving_stones", "sett", "paved",
    "concrete:plates", "concrete:lanes", "metal"
}

# Hiking difficulty scale — if present, it's a hiking trail
SAC_SCALES = {
    "hiking", "mountain_hiking", "demanding_mountain_hiking",
    "alpine_hiking", "demanding_alpine_hiking", "difficult_alpine_hiking"
}


def classify_trail(tags) -> Optional[str]:
    """
    Classify a way as 'mtb', 'hiking', or None (skip).
    Returns the style string or None if it shouldn't be imported.
    """
    highway = tags.get("highway")

    # ---- QUICK REJECT ----
    # Not a trail-like highway
    if highway not in TRAIL_HIGHWAYS:
        return None

    # Paved surface = not a trail (catches urban cycleways)
    surface = tags.get("surface")
    if surface in PAVED_SURFACES:
        return None

    # Skip indoor or private
    if tags.get("indoor") == "yes":
        return None
    if tags.get("access") in ("private", "no"):
        return None

    # ---- MTB DETECTION (checked first, higher priority) ----
    # 1. Any MTB-specific tag present → MTB
    for tag in MTB_INDICATOR_TAGS:
        if tags.get(tag) is not None:
            return "mtb"

    # 2. Explicit mtb=yes/designated
    if tags.get("mtb") in ("yes", "designated"):
        return "mtb"

    # 3. route=mtb
    if tags.get("route") == "mtb":
        return "mtb"

    # 4. bicycle=designated on off-road paths/tracks (not cycleway)
    if tags.get("bicycle") in ("yes", "designated") and highway in ("track", "path", "bridleway"):
        if surface not in PAVED_SURFACES:
            return "mtb"

    # ---- HIKING DETECTION ----
    # 1. SAC scale present → hiking
    if tags.get("sac_scale") in SAC_SCALES:
        return "hiking"

    # 2. Explicit hiking tags
    if tags.get("route") == "hiking":
        return "hiking"

    # 3. foot=designated on paths
    if tags.get("foot") in ("yes", "designated") and highway in ("path", "footway", "bridleway"):
        # But only if it's off-road
        if surface not in PAVED_SURFACES:
            return "hiking"

    # ---- CATCH-ALL for unmarked off-road tracks/paths ----
    # highway=track with tracktype grade 3-5 = rough dirt roads good for MTB
    tracktype = tags.get("tracktype")
    if highway == "track" and tracktype in ("grade3", "grade4", "grade5"):
        return "mtb"

    # highway=path with off-road surface and no other classification → hiking
    if highway == "path" and surface in OFFROAD_SURFACES:
        return "hiking"

    return None


def extract_difficulty(tags, style: str) -> Optional[str]:
    """Extract the most relevant difficulty rating."""
    if style == "mtb":
        # Prefer mtb:scale, then mtb:scale:imba
        return tags.get("mtb:scale") or tags.get("mtb:scale:imba")
    else:
        return tags.get("sac_scale")


class TrailHandler(osmium.SimpleHandler):
    def __init__(self):
        super().__init__()
        self.buffer = []
        self.total = 0
        self.skipped_short = 0
        self.skipped_filter = 0
        self.ways_processed = 0

    def way(self, w):
        self.ways_processed += 1
        if self.ways_processed % 100000 == 0:
            print(f"🔄 Processed {self.ways_processed:,} ways... (Inserted: {self.total}, Filtered: {self.skipped_filter}, Short: {self.skipped_short})")

        tags = w.tags

        # Classify
        style = classify_trail(tags)
        if style is None:
            self.skipped_filter += 1
            return

        # Get coordinates
        coords = [(n.lon, n.lat) for n in w.nodes if n.location.valid()]
        if len(coords) < 2:
            return

        line = LineString(coords)

        # Accurate length check
        length_m = geod.geometry_length(line)
        if length_m < MIN_LENGTH_M:
            self.skipped_short += 1
            return

        trail = {
            "name": tags.get("name", ""),
            "description": tags.get("description", ""),
            "difficulty": extract_difficulty(tags, style),
            "style": style,
            "coordinates": coords,
            "created_by": None,
        }

        self.buffer.append(trail)

        if len(self.buffer) >= BATCH_SIZE:
            self.flush()

    def flush(self):
        if not self.buffer:
            return

        time.sleep(2)

        max_retries = 3
        for attempt in range(max_retries):
            try:
                res = supabase.table("trails").insert(self.buffer).execute()
                self.total += len(self.buffer)
                print(f"✅ Inserted {self.total} trails so far")
                break
            except Exception as e:
                print(f"⚠️ Insert error on attempt {attempt + 1}/{max_retries}: {e}")
                if attempt < max_retries - 1:
                    time.sleep(2 ** attempt)  # Exponential backoff: 1s, 2s
                else:
                    print(f"❌ Failed to insert batch after {max_retries} attempts. Dropping {len(self.buffer)} trails.")

        self.buffer.clear()


if __name__ == "__main__":
    handler = TrailHandler()
    print(f"🚀 Processing {OSM_FILE}...")
    handler.apply_file(OSM_FILE, locations=True)
    handler.flush()
    print(f"\n🎉 Done!")
    print(f"   Inserted:       {handler.total}")
    print(f"   Skipped (short): {handler.skipped_short}")
    print(f"   Skipped (filter): {handler.skipped_filter}")