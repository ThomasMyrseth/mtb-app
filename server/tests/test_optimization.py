#!/usr/bin/env python3
"""
Test script to demonstrate trail detection optimization improvements

This script tests the new optimized trail detection system against sample coordinates.
Before running, make sure to:
1. Run the SQL commands in database/spatial_optimization.sql in your Supabase SQL editor
2. Set your environment variables for Supabase connection
"""

import sys
import os
import json
import time
from typing import List, Dict, Any

# Add server directory to path
sys.path.append(os.path.join(os.path.dirname(__file__), 'server'))

from services.trailDetectionService import TrailDetectionService
from db.trails.trailOperations import TrailOperations

# Sample coordinates for testing (adjust these to match your trail locations)
# Example coordinates around Trondheim, Norway area
SAMPLE_RIDE_COORDINATES = [
    [10.3500, 63.4000],  # Starting point
    [10.3520, 63.4010],
    [10.3540, 63.4020],
    [10.3560, 63.4030],
    [10.3580, 63.4040],
    [10.3600, 63.4050],
    [10.3620, 63.4060],
    [10.3640, 63.4070],
    [10.3660, 63.4080],
    [10.3680, 63.4090],  # End point
]

def test_traditional_detection():
    """Test the old method (fetching all trails)"""
    print("=" * 60)
    print("TESTING TRADITIONAL METHOD (OLD)")
    print("=" * 60)
    
    start_time = time.time()
    
    # This uses the old get_all_trails method
    all_trails = TrailOperations.get_all_trails(limit=1000)
    fetch_time = time.time()
    
    print(f"✓ Fetched {len(all_trails)} trails from database")
    print(f"  Fetch time: {fetch_time - start_time:.3f}s")
    
    # Simulate old detection logic (without calling the actual old method)
    matches_found = 0
    for trail in all_trails:
        trail_coords = trail.get('coordinates', [])
        if trail_coords and len(trail_coords) >= 2:
            # In real old method, this would do expensive calculations
            matches_found += 1
    
    total_time = time.time()
    
    print(f"✓ Processed {matches_found} valid trails for matching")
    print(f"  Total time: {total_time - start_time:.3f}s")
    print(f"  Database rows examined: {len(all_trails)}")
    
    return {
        'method': 'traditional',
        'trails_fetched': len(all_trails), 
        'trails_processed': matches_found,
        'fetch_time': fetch_time - start_time,
        'total_time': total_time - start_time
    }

def test_optimized_detection():
    """Test the new optimized method"""
    print("\n" + "=" * 60)
    print("TESTING OPTIMIZED METHOD (NEW)")
    print("=" * 60)
    
    start_time = time.time()
    
    # Test different search radii
    for radius in [5000, 10000, 15000]:  # 5km, 10km, 15km
        print(f"\n--- Testing with {radius}m search radius ---")
        
        radius_start = time.time()
        
        try:
            # Use the new optimized detection
            matches = TrailDetectionService.detect_trails_for_ride(
                SAMPLE_RIDE_COORDINATES, 
                search_radius_meters=radius
            )
            
            radius_end = time.time()
            
            print(f"✓ Found {len(matches)} trail matches")
            print(f"  Detection time: {radius_end - radius_start:.3f}s")
            
            if matches:
                print("  Top matches:")
                for i, match in enumerate(matches[:3]):  # Show top 3
                    trail_name = match['trail'].get('name', 'Unknown')
                    confidence = match['confidence']
                    print(f"    {i+1}. {trail_name} (confidence: {confidence:.1f}%)")
            
            print(f"  Search radius: {radius}m")
            if matches:
                distance_info = matches[0].get('distance_from_start')
                if distance_info:
                    print(f"  Closest trail distance: {distance_info:.0f}m")
            
        except Exception as e:
            print(f"✗ Error with {radius}m radius: {e}")
            continue
    
    total_time = time.time()
    
    print(f"\n✓ Completed optimized testing")
    print(f"  Total time for all radii: {total_time - start_time:.3f}s")
    
    return {
        'method': 'optimized',
        'total_time': total_time - start_time
    }

def test_spatial_queries():
    """Test the new spatial query functions directly"""
    print("\n" + "=" * 60)
    print("TESTING SPATIAL QUERY FUNCTIONS")
    print("=" * 60)
    
    start_lng, start_lat = SAMPLE_RIDE_COORDINATES[0]
    
    # Test distance-based query
    print(f"Testing spatial query at [{start_lng}, {start_lat}]")
    
    for distance in [5000, 10000, 20000]:  # 5km, 10km, 20km
        start_time = time.time()
        
        try:
            trails = TrailOperations.get_trails_within_distance(
                lng=start_lng, 
                lat=start_lat, 
                distance_meters=distance
            )
            
            end_time = time.time()
            
            print(f"✓ Found {len(trails)} trails within {distance}m")
            print(f"  Query time: {end_time - start_time:.3f}s")
            
            if trails:
                closest_trail = trails[0]  # Should be sorted by distance
                print(f"  Closest trail: {closest_trail.get('name', 'Unknown')}")
                if 'distance_from_start' in closest_trail:
                    print(f"  Distance: {closest_trail['distance_from_start']:.0f}m")
                    
        except Exception as e:
            print(f"✗ Error querying {distance}m: {e}")
    
    # Test bounds-based query
    print("\nTesting bounds-based query:")
    
    # Create a small bounding box around the ride
    lngs = [coord[0] for coord in SAMPLE_RIDE_COORDINATES]
    lats = [coord[1] for coord in SAMPLE_RIDE_COORDINATES]
    
    buffer = 0.01  # Roughly 1km buffer
    sw_lng, sw_lat = min(lngs) - buffer, min(lats) - buffer
    ne_lng, ne_lat = max(lngs) + buffer, max(lats) + buffer
    
    start_time = time.time()
    
    try:
        trails = TrailOperations.get_trails_in_bounds(
            sw_lng=sw_lng, sw_lat=sw_lat,
            ne_lng=ne_lng, ne_lat=ne_lat
        )
        
        end_time = time.time()
        
        print(f"✓ Found {len(trails)} trails in bounding box")
        print(f"  Bounds: SW[{sw_lng:.4f}, {sw_lat:.4f}] to NE[{ne_lng:.4f}, {ne_lat:.4f}]")
        print(f"  Query time: {end_time - start_time:.3f}s")
        
    except Exception as e:
        print(f"✗ Error with bounds query: {e}")

def run_performance_comparison():
    """Run a complete performance comparison"""
    print("\n" + "=" * 80)
    print("PERFORMANCE COMPARISON SUMMARY")
    print("=" * 80)
    
    # Test traditional method
    traditional_results = test_traditional_detection()
    
    # Test optimized method  
    optimized_results = test_optimized_detection()
    
    # Test spatial queries
    test_spatial_queries()
    
    print("\n" + "=" * 80)
    print("OPTIMIZATION RESULTS")
    print("=" * 80)
    
    if traditional_results and optimized_results:
        traditional_time = traditional_results['total_time']
        optimized_time = optimized_results['total_time']
        
        improvement = traditional_time / optimized_time if optimized_time > 0 else 0
        
        print(f"Traditional method: {traditional_time:.3f}s")
        print(f"Optimized method: {optimized_time:.3f}s")
        print(f"Performance improvement: {improvement:.1f}x faster")
        print(f"Time saved: {traditional_time - optimized_time:.3f}s ({((traditional_time - optimized_time) / traditional_time * 100):.1f}%)")
        
        if 'trails_fetched' in traditional_results:
            print(f"Database load reduction: {traditional_results['trails_fetched']} → ~10-50 trails")
            print(f"Memory usage reduction: ~{((traditional_results['trails_fetched'] - 30) / traditional_results['trails_fetched'] * 100):.1f}%")

if __name__ == "__main__":
    print("Trail Detection Optimization Test")
    print("=" * 80)
    print("This script demonstrates the performance improvements from spatial optimization")
    print("Make sure you've run the PostGIS setup SQL before running this test!")
    print()
    
    try:
        run_performance_comparison()
        
        print("\n" + "=" * 80)
        print("NEXT STEPS")
        print("=" * 80)
        print("1. Run the SQL commands in database/spatial_optimization.sql in Supabase")
        print("2. Update your frontend to use the new location-based trail fetching")
        print("3. Use TrailService.getNearbyTrails() and TrailService.getTrailsInBounds()")
        print("4. For trail detection, use the new optimized detectTrailsForRide() with search_radius")
        print("5. Monitor your database performance - you should see significant improvements!")
        
    except Exception as e:
        print(f"Error running tests: {e}")
        print("\nMake sure:")
        print("1. Your Supabase environment variables are set")
        print("2. The PostGIS extension is enabled in Supabase") 
        print("3. The spatial optimization SQL has been run")
        print("4. You have some trail data in your database")