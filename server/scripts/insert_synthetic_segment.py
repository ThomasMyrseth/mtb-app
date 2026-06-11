"""Insert a synthetic segment for a given trail ID."""
import sys
import uuid
from datetime import datetime, timezone, timedelta

sys.path.insert(0, '/Users/thomasmyrseth1/Documents/AI/mtb/server')

from dotenv import load_dotenv
load_dotenv('/Users/thomasmyrseth1/Documents/AI/mtb/server/.env.dev')

from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session
from geoalchemy2.shape import from_shape
from shapely.geometry import LineString
import os

from db.trails.database import Trail
from db.segments.database import Segment, SegmentRide
from db.user.database import User        # registers users FK table
from db.rides.database import Ride       # registers ride FK table
from db.downsample import downsample_coords

DATABASE_URL = os.getenv('DATABASE_URL')
TRAIL_ID = '9a882e38-3a59-4dcb-80d9-3546b48039b8'

engine = create_engine(DATABASE_URL)

with Session(engine) as session:
    trail = session.get(Trail, uuid.UUID(TRAIL_ID))
    if not trail:
        print(f"Trail {TRAIL_ID} not found.")
        sys.exit(1)

    print(f"Found trail: {trail.name!r}, coords count: {len(trail.coordinates) if trail.coordinates else 0}")

    if not trail.coordinates or len(trail.coordinates) < 2:
        print("Trail has no usable coordinates.")
        sys.exit(1)

    # Take the first 30% of the trail as the synthetic segment
    coords = trail.coordinates
    end_idx = max(2, int(len(coords) * 0.3))
    seg_coords = coords[:end_idx]

    # Find an existing user and ride to satisfy FK constraints
    user_row = session.execute(text("SELECT id FROM users LIMIT 1")).fetchone()
    if not user_row:
        print("No users found in DB.")
        sys.exit(1)
    user_id = user_row[0]
    print(f"Using user_id: {user_id}")

    ride_row = session.execute(text("SELECT id FROM ride LIMIT 1")).fetchone()
    if not ride_row:
        print("No rides found in DB.")
        sys.exit(1)
    ride_id = ride_row[0]
    print(f"Using ride_id: {ride_id}")

    coords_2d = [[c[0], c[1]] for c in seg_coords]

    def safe_downsample(coords, threshold):
        result = downsample_coords(coords, threshold)
        return result if len(result) >= 2 else coords

    geom = from_shape(LineString(coords_2d), srid=4326)

    now = datetime.now(timezone.utc)
    seg = Segment(
        id=uuid.uuid4(),
        created_at=now,
        name=f"Synthetic segment – {trail.name or TRAIL_ID[:8]}",
        coordinates=seg_coords,
        created_by=user_id,
        ride_count=1,
        ridden_by=[user_id],
        trail_id=trail.id,
        geom=geom,
        geom_geog=from_shape(LineString(coords_2d), srid=4326),
        geom_z14=from_shape(LineString(safe_downsample(coords_2d, 0.0002)), srid=4326),
        geom_z10=from_shape(LineString(safe_downsample(coords_2d, 0.003)), srid=4326),
    )
    session.add(seg)
    session.flush()

    seg_ride = SegmentRide(
        id=uuid.uuid4(),
        segment_id=seg.id,
        created_at=now,
        user_id=user_id,
        ride_id=ride_id,
        start_time=now - timedelta(minutes=5),
        end_time=now,
    )
    session.add(seg_ride)
    session.commit()

    print(f"\nInserted segment: {seg.id}")
    print(f"  name      : {seg.name}")
    print(f"  trail_id  : {seg.trail_id}")
    print(f"  coord pts : {len(seg_coords)}")
    print(f"  ride id   : {seg_ride.id}")
