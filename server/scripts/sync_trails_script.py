import requests
import time
import math

API_URL = "http://localhost:8080/trails/sync-bounds"

HEADERS = {
    "Content-Type": "application/json"
}

# Europe bounds
EUROPE_BOUNDS = {
    "south": 34.5,
    "north": 71.5,
    "west": -25.0,
    "east": 45.0
}

NORWAY_BOUNDS = {
    "south": 57.8,
    "west": 4.0,
    "north": 71.5,
    "east": 31.5
}

OSLO_BBOX = {
    'south': 59.75,
    'west': 10.4,
    'north': 60.1,
    'east': 11.0
}

# Tile size in degrees (1° ≈ 111km)
LAT_STEP = 1.0
LON_STEP = 1.0

MIN_TRAIL_LENGTH_METERS = 1000  # minimum trail length to consider

REQUEST_DELAY = 1.0  # seconds between requests (important for OSM)



def frange(start, stop, step):
    while start < stop:
        yield round(start, 6)
        start += step


def sync_tile_with_retry(south, west, north, east, max_retries=5, min_trail_length_meters=MIN_TRAIL_LENGTH_METERS):
    delay = 5  # seconds

    for attempt in range(1, max_retries + 1):
        response = requests.post(API_URL, json={
            "bounds": {
                "south": south,
                "west": west,
                "north": north,
                "east": east
            },
            "min_trail_length_meters": min_trail_length_meters
        }, headers=HEADERS)

        if response.status_code == 200:
            print(f"✅ Synced [{south},{west}] → [{north},{east}]")
            return True

        if response.status_code == 404:
            print(f"⚠️ No trails in tile [{south},{west}]")
            return True

        # Overpass load error
        print(
            f"⏳ Overpass busy (attempt {attempt}/{max_retries}) "
            f"— sleeping {delay}s"
        )
        time.sleep(delay)
        delay *= 2  # exponential backoff

    print(f"❌ Tile failed permanently [{south},{west}]")
    return False

def sync_area(bounds=EUROPE_BOUNDS, min_trail_length_meters=MIN_TRAIL_LENGTH_METERS):
    lat_ranges = list(frange(bounds["south"], bounds["north"], LAT_STEP))
    lon_ranges = list(frange(bounds["west"], bounds["east"], LON_STEP))

    total_tiles = len(lat_ranges) * len(lon_ranges)
    current = 1

    for south in lat_ranges:
        for west in lon_ranges:
            north = min(south + LAT_STEP, EUROPE_BOUNDS["north"])
            east = min(west + LON_STEP, EUROPE_BOUNDS["east"])

            print(f"📦 Tile {current}/{total_tiles}")
            sync_tile_with_retry(south, west, north, east, min_trail_length_meters=min_trail_length_meters)
            current += 1

            time.sleep(REQUEST_DELAY)


if __name__ == "__main__":
    sync_area(NORWAY_BOUNDS, MIN_TRAIL_LENGTH_METERS)