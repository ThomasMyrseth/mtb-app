#!/usr/bin/env python3
"""
Debug script to check ride and trail geometry status
Run from server directory: python3 debug_geometry.py
"""

from db.createClient import get_supabase

def debug_geometry():
    supabase = get_supabase()
    
    print("=" * 60)
    print("RIDE GEOMETRY DEBUG")
    print("=" * 60)
    
    # Check rides with and without geometry
    result = supabase.table('ride').select('id, title, geom, is_public').limit(10).execute()
    rides = result.data if result.data else []
    
    print(f"\nFound {len(rides)} rides (showing up to 10)")
    for ride in rides:
        has_geom = ride.get('geom') is not None
        print(f"  - ID: {ride.get('id')[:20]}... | Title: {ride.get('title', 'N/A')[:20]} | geom: {'✅' if has_geom else '❌'} | public: {ride.get('is_public')}")
    
    # Count is shown above
    
    # Check ride_data for a specific ride
    if rides:
        first_ride_id = rides[0].get('id')
        rd_result = supabase.table('ride_data').select('id, ride_id, latitude, longitude').eq('ride_id', first_ride_id).limit(5).execute()
        rd_count = len(rd_result.data) if rd_result.data else 0
        print(f"\n📍 ride_data for first ride ({first_ride_id[:20]}...): {rd_count} points")
        if rd_result.data:
            for rd in rd_result.data[:3]:
                print(f"     lat: {rd.get('latitude')}, lng: {rd.get('longitude')}")
    
    print("\n" + "=" * 60)
    print("TRAIL GEOMETRY DEBUG")
    print("=" * 60)
    
    # Check trails with and without geometry
    trail_result = supabase.table('trails').select('id, name, geom, geom_z10, geom_z14, coordinates').limit(10).execute()
    trails = trail_result.data if trail_result.data else []
    
    print(f"\nFound {len(trails)} trails (showing up to 10)")
    for trail in trails:
        has_geom = trail.get('geom') is not None
        has_z10 = trail.get('geom_z10') is not None
        has_z14 = trail.get('geom_z14') is not None
        coords = trail.get('coordinates', [])
        coord_count = len(coords) if isinstance(coords, list) else 0
        print(f"  - {trail.get('name', 'N/A')[:25]} | geom: {'✅' if has_geom else '❌'} | z10: {'✅' if has_z10 else '❌'} | z14: {'✅' if has_z14 else '❌'} | coords: {coord_count}")
    
    print("\n" + "=" * 60)
    print("DATABASE FUNCTIONS CHECK")
    print("=" * 60)
    
    # Test get_rides_in_tile function with a sample tile
    try:
        tile_result = supabase.rpc('get_rides_in_tile', {'tile_z': 10, 'tile_x': 530, 'tile_y': 350}).execute()
        print(f"\n🗺️  get_rides_in_tile(10, 530, 350): {len(tile_result.data) if tile_result.data else 0} rides")
    except Exception as e:
        print(f"\n❌ get_rides_in_tile error: {e}")
    
    try:
        trail_tile_result = supabase.rpc('get_trails_in_tile', {'tile_z': 10, 'tile_x': 530, 'tile_y': 350}).execute()
        print(f"🗺️  get_trails_in_tile(10, 530, 350): {len(trail_tile_result.data) if trail_tile_result.data else 0} trails")
    except Exception as e:
        print(f"❌ get_trails_in_tile error: {e}")
    
    print("\n" + "=" * 60)
    print("RECOMMENDATIONS")
    print("=" * 60)
    
    # Check if any rides have NULL geom but have ride_data
    print("\nTo fix existing rides without geometry, run this SQL in Supabase:")
    print("""
-- Rebuild geometry for ALL rides that have ride_data
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN SELECT DISTINCT ride_id FROM ride_data LOOP
        PERFORM build_ride_geometry(r.ride_id);
    END LOOP;
END $$;

-- OR for a single ride:
-- SELECT build_ride_geometry('YOUR_RIDE_ID');
""")

if __name__ == "__main__":
    debug_geometry()
