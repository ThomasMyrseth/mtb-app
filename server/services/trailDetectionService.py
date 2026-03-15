import math
from typing import List, Dict, Any, Tuple, Optional
from db.trails.trailOperations import TrailOperations

class TrailDetectionService:
    """Service for detecting which trails a ride matches"""
    
    # Detection parameters
    PROXIMITY_THRESHOLD = 50  # meters - how close a point must be to count as "on trail"
    ENDPOINT_THRESHOLD = 100  # meters - max distance from trail start/end to ride points
    MIN_MATCH_PERCENTAGE = 30  # minimum % of ride points that must match trail
    MIN_TRAIL_COVERAGE = 20   # minimum % of trail that must be covered by ride
    MIN_PATH_SIMILARITY = 0.6  # minimum path similarity score (0-1)
    
    # @classmethod
    # def detect_trails_for_ride(cls, ride_coordinates: List[List[float]], 
    #                          search_radius_meters: int = 15000) -> List[Dict[str, Any]]:
    #     """
    #     Detect which trails match a ride's GPS coordinates using spatial optimization
        
    #     Args:
    #         ride_coordinates: List of [lng, lat] coordinate pairs from the ride
    #         search_radius_meters: Radius in meters to search for trails (default: 15km)
            
    #     Returns:
    #         List of matching trails with confidence scores
    #     """
    #     if not ride_coordinates or len(ride_coordinates) < 2:
    #         return []
        
    #     # Get the starting point of the ride for spatial filtering (not strictly needed for new function but kept for logging)
    #     start_lng, start_lat = ride_coordinates[0]
        
    #     print(f"Detecting trails for ride with {len(ride_coordinates)} points starting at [{start_lng}, {start_lat}]")
        
    #     # Use new SQL-based trail detection (MAJOR OPTIMIZATION)
    #     # This replaces the entire candidate trail search and manual point-by-point matching loop
    #     sql_matches = TrailOperations.get_ridden_trails(
    #         ride_coordinates=ride_coordinates,
    #         min_coverage=cls.MIN_TRAIL_COVERAGE / 100.0,
    #         match_tolerance_meters=cls.PROXIMITY_THRESHOLD
    #     )
        
    #     print(f"SQL detection found {len(sql_matches)} matching trails")
        
    #     matches = []
        
    #     for match in sql_matches:
    #         # Reconstruct trail object for backward compatibility
    #         trail = {
    #             'id': match.get('id'),
    #             'name': match.get('name'),
    #             'description': match.get('description'),
    #             'difficulty': match.get('difficulty'),
    #             'style': match.get('style'),
    #             'coordinates': match.get('coordinates'),
    #             'created_at': match.get('created_at'),
    #             'created_by': match.get('created_by')
    #         }
            
    #         trail_coverage = match.get('coverage_ratio', 0) * 100
    #         matched_points = match.get('matched_points', 0)
    #         total_points = match.get('total_points', 0)
            
    #         # Estimate match percentage (how much of the ride is on the trail)
    #         match_percentage = (matched_points / len(ride_coordinates)) * 100 if ride_coordinates else 0
            
    #         # Since SQL function focuses on point proximity, we'll use a simplified confidence
    #         # based on trail coverage and match percentage.
    #         # We use path_similarity = 1.0 (placeholder) as the SQL function already does proximity matching.
    #         path_similarity = 1.0 
            
    #         confidence = cls._calculate_confidence(
    #             match_percentage=match_percentage,
    #             trail_coverage=trail_coverage,
    #             path_similarity=path_similarity
    #         )
            
    #         if confidence > 0:
    #             match_data = {
    #                 'trail': trail,
    #                 'confidence': confidence,
    #                 'match_percentage': match_percentage,
    #                 'trail_coverage': trail_coverage,
    #                 'path_similarity': path_similarity,
    #                 'matched_points': matched_points
    #             }
                
    #             matches.append(match_data)
        
    #     # Sort by confidence score (highest first)
    #     matches.sort(key=lambda x: x['confidence'], reverse=True)
        
    #     print(f"Trail detection completed: {len(matches)} trails matched with confidence > 0")
        
    #     return matches
    
    @classmethod
    def detect_trails_for_ride(cls, ride_coordinates: List[List[float]], buffer_meters: int = 1000) -> List[Dict[str, Any]]:
        """
        Detect trails using bounding box optimization - even faster for long rides
        
        Args:
            ride_coordinates: List of [lng, lat] coordinate pairs from the ride
            buffer_meters: Buffer around ride bounds in meters (default: 5km)
            
        Returns:
            List of matching trails with confidence scores
        """
        if not ride_coordinates or len(ride_coordinates) < 2:
            return []
        
        # Calculate bounding box of the ride
        lngs = [coord[0] for coord in ride_coordinates]
        lats = [coord[1] for coord in ride_coordinates]
        
        min_lng, max_lng = min(lngs), max(lngs)
        min_lat, max_lat = min(lats), max(lats)
        
        # Add buffer (rough conversion: 1 degree ≈ 111km, buffer in degrees)
        buffer_deg = buffer_meters / 111000
        
        sw_lng, sw_lat = min_lng - buffer_deg, min_lat - buffer_deg
        ne_lng, ne_lat = max_lng + buffer_deg, max_lat + buffer_deg
        
        print(f"Detecting trails for ride bounds: SW[{sw_lng:.4f}, {sw_lat:.4f}] to NE[{ne_lng:.4f}, {ne_lat:.4f}]")
        
        # Use bounding box query to get candidate trails
        candidate_trails = TrailOperations.get_ridden_trails(ride_coordinates=ride_coordinates, min_coverage=0.6, match_tolerance_meters=20, sample_step_meters=10)
        
        print(f"Found {len(candidate_trails)} candidate trails within bounds (instead of loading all trails)")
        
        matches = []
        
        for trail in candidate_trails:
            trail_coords = trail.get('coordinates', [])
            if not trail_coords or len(trail_coords) < 2:
                continue
            
            # # First check if trail endpoints are near the ride path
            # if not cls._check_trail_endpoints(ride_coordinates, trail_coords):
            #     continue
            
            # # Calculate detailed match score
            match_result = cls._calculate_trail_match(ride_coordinates, trail_coords)
            
            if match_result['confidence'] > 0:
                matches.append({
                    'trail': trail,
                    'confidence': -1,
                    'match_percentage': -1,
                    'trail_coverage': -1,
                    'path_similarity': -1,
                    'matched_points': -1
                })
        
        # Sort by confidence score (highest first)
        matches.sort(key=lambda x: x['confidence'], reverse=True)
        
        print(f"Trail detection completed: {len(matches)} trails matched with confidence > 0")
        
        return matches
    
    @classmethod
    def _check_trail_endpoints(cls, ride_coords: List[List[float]], trail_coords: List[List[float]]) -> bool:
        """
        Check if trail start and end points are within reasonable distance of the ride path
        
        Args:
            ride_coords: Ride GPS coordinates [[lng, lat], ...]
            trail_coords: Trail GPS coordinates [[lng, lat], ...]
            
        Returns:
            True if both endpoints are close to the ride path
        """
        if not ride_coords or not trail_coords:
            return False
        
        trail_start = trail_coords[0]
        trail_end = trail_coords[-1]
        
        # Check if trail start is close to any ride point
        start_close = any(
            cls._haversine_distance(trail_start, ride_point) <= cls.ENDPOINT_THRESHOLD 
            for ride_point in ride_coords
        )
        
        # Check if trail end is close to any ride point
        end_close = any(
            cls._haversine_distance(trail_end, ride_point) <= cls.ENDPOINT_THRESHOLD 
            for ride_point in ride_coords
        )
        
        return start_close and end_close
    
    @classmethod
    def _calculate_trail_match(cls, ride_coords: List[List[float]], trail_coords: List[List[float]]) -> Dict[str, Any]:
        """
        Calculate how well a ride matches a specific trail
        
        Args:
            ride_coords: Ride GPS coordinates [[lng, lat], ...]
            trail_coords: Trail GPS coordinates [[lng, lat], ...]
            
        Returns:
            Dictionary with match metrics
        """
        if not ride_coords or not trail_coords:
            return {
                'confidence': 0,
                'match_percentage': 0,
                'trail_coverage': 0,
                'path_similarity': 0,
                'matched_points': 0
            }
        
        # Convert trail coordinates to line segments
        trail_segments = cls._create_trail_segments(trail_coords)
        
        matched_ride_points = 0
        matched_trail_segments = set()
        
        # Check each ride point against trail
        for ride_point in ride_coords:
            closest_distance, segment_index = cls._find_closest_point_to_trail(ride_point, trail_segments)
            
            if closest_distance <= cls.PROXIMITY_THRESHOLD:
                matched_ride_points += 1
                matched_trail_segments.add(segment_index)
        
        # Calculate basic metrics
        match_percentage = (matched_ride_points / len(ride_coords)) * 100 if ride_coords else 0
        trail_coverage = (len(matched_trail_segments) / len(trail_segments)) * 100 if trail_segments else 0
        
        # Calculate path similarity (direction and sequence matching)
        path_similarity = cls._calculate_path_similarity(ride_coords, trail_coords)
        
        # Calculate confidence score
        confidence = cls._calculate_confidence(match_percentage, trail_coverage, path_similarity)
        
        return {
            'confidence': confidence,
            'match_percentage': match_percentage,
            'trail_coverage': trail_coverage,
            'path_similarity': path_similarity,
            'matched_points': matched_ride_points
        }
    
    @classmethod
    def _calculate_path_similarity(cls, ride_coords: List[List[float]], trail_coords: List[List[float]]) -> float:
        """
        Calculate how similar the ride path is to the trail path in terms of direction and sequence
        
        Args:
            ride_coords: Ride GPS coordinates
            trail_coords: Trail GPS coordinates
            
        Returns:
            Similarity score (0-1)
        """
        if len(ride_coords) < 3 or len(trail_coords) < 3:
            return 0.5  # Not enough points to calculate similarity
        
        # Sample points to reduce computation
        ride_sample = cls._sample_coordinates(ride_coords, 20)
        trail_sample = cls._sample_coordinates(trail_coords, 20)
        
        # Calculate bearing sequences for both paths
        ride_bearings = cls._calculate_bearing_sequence(ride_sample)
        trail_bearings = cls._calculate_bearing_sequence(trail_sample)
        
        if not ride_bearings or not trail_bearings:
            return 0.5
        
        # Compare bearing sequences
        similarity = cls._compare_bearing_sequences(ride_bearings, trail_bearings)
        
        # Also check if ride follows trail in correct direction
        direction_similarity = cls._check_direction_similarity(ride_sample, trail_sample)
        
        # Combine both metrics
        return (similarity * 0.7) + (direction_similarity * 0.3)
    
    @classmethod
    def _sample_coordinates(cls, coords: List[List[float]], max_points: int) -> List[List[float]]:
        """Sample coordinates to reduce computation while preserving path shape"""
        if len(coords) <= max_points:
            return coords
        
        step = len(coords) // max_points
        return [coords[i] for i in range(0, len(coords), step)]
    
    @classmethod
    def _calculate_bearing_sequence(cls, coords: List[List[float]]) -> List[float]:
        """Calculate the bearing (direction) between consecutive points"""
        bearings = []
        
        for i in range(len(coords) - 1):
            bearing = cls._calculate_bearing(coords[i], coords[i + 1])
            bearings.append(bearing)
        
        return bearings
    
    @classmethod
    def _calculate_bearing(cls, coord1: List[float], coord2: List[float]) -> float:
        """Calculate bearing between two coordinates in degrees"""
        lat1, lon1 = math.radians(coord1[1]), math.radians(coord1[0])
        lat2, lon2 = math.radians(coord2[1]), math.radians(coord2[0])
        
        dlon = lon2 - lon1
        
        y = math.sin(dlon) * math.cos(lat2)
        x = math.cos(lat1) * math.sin(lat2) - math.sin(lat1) * math.cos(lat2) * math.cos(dlon)
        
        bearing = math.atan2(y, x)
        bearing = math.degrees(bearing)
        bearing = (bearing + 360) % 360  # Normalize to 0-360
        
        return bearing
    
    @classmethod
    def _compare_bearing_sequences(cls, bearings1: List[float], bearings2: List[float]) -> float:
        """Compare two sequences of bearings to determine similarity"""
        if not bearings1 or not bearings2:
            return 0
        
        # Use dynamic time warping or simple correlation
        min_len = min(len(bearings1), len(bearings2))
        max_len = max(len(bearings1), len(bearings2))
        
        # Simple approach: compare overlapping portions
        total_difference = 0
        comparisons = 0
        
        for i in range(min_len):
            # Calculate angular difference (accounting for 0/360 wrap-around)
            diff = abs(bearings1[i] - bearings2[i])
            if diff > 180:
                diff = 360 - diff
            
            total_difference += diff
            comparisons += 1
        
        if comparisons == 0:
            return 0
        
        average_difference = total_difference / comparisons
        # Convert to similarity score (0-1, where 1 is perfect match)
        similarity = max(0, 1 - (average_difference / 90))  # 90 degrees = 0.5 similarity
        
        return similarity
    
    @classmethod
    def _check_direction_similarity(cls, ride_coords: List[List[float]], trail_coords: List[List[float]]) -> float:
        """Check if the ride generally follows the trail in the correct direction"""
        if len(ride_coords) < 2 or len(trail_coords) < 2:
            return 0.5
        
        # Compare overall direction from start to end
        ride_start, ride_end = ride_coords[0], ride_coords[-1]
        trail_start, trail_end = trail_coords[0], trail_coords[-1]
        
        ride_bearing = cls._calculate_bearing(ride_start, ride_end)
        trail_bearing = cls._calculate_bearing(trail_start, trail_end)
        trail_bearing_reverse = (trail_bearing + 180) % 360
        
        # Check similarity to forward direction
        forward_diff = abs(ride_bearing - trail_bearing)
        if forward_diff > 180:
            forward_diff = 360 - forward_diff
        
        # Check similarity to reverse direction
        reverse_diff = abs(ride_bearing - trail_bearing_reverse)
        if reverse_diff > 180:
            reverse_diff = 360 - reverse_diff
        
        # Return best match (prefer forward direction)
        forward_similarity = max(0, 1 - (forward_diff / 180))
        reverse_similarity = max(0, 1 - (reverse_diff / 180)) * 0.9  # Slight penalty for reverse
        
        return max(forward_similarity, reverse_similarity)
    
    @classmethod
    def _create_trail_segments(cls, trail_coords: List[List[float]]) -> List[Dict[str, Any]]:
        """Create line segments from trail coordinates"""
        segments = []
        
        for i in range(len(trail_coords) - 1):
            segments.append({
                'start': trail_coords[i],
                'end': trail_coords[i + 1],
                'index': i
            })
        
        return segments
    
    @classmethod
    def _find_closest_point_to_trail(cls, point: List[float], trail_segments: List[Dict[str, Any]]) -> Tuple[float, int]:
        """Find the closest distance from a point to any segment of the trail"""
        min_distance = float('inf')
        closest_segment_index = -1
        
        for segment in trail_segments:
            distance = cls._point_to_line_distance(point, segment['start'], segment['end'])
            
            if distance < min_distance:
                min_distance = distance
                closest_segment_index = segment['index']
        
        return min_distance, closest_segment_index
    
    @classmethod
    def _point_to_line_distance(cls, point: List[float], line_start: List[float], line_end: List[float]) -> float:
        """Calculate the shortest distance from a point to a line segment"""
        px, py = point[0], point[1]
        x1, y1 = line_start[0], line_start[1]
        x2, y2 = line_end[0], line_end[1]
        
        # Calculate the squared length of the line segment
        line_length_sq = (x2 - x1) ** 2 + (y2 - y1) ** 2
        
        if line_length_sq == 0:
            # Line segment is actually a point
            return cls._haversine_distance(point, line_start)
        
        # Calculate the parameter t for the closest point on the line
        t = max(0, min(1, ((px - x1) * (x2 - x1) + (py - y1) * (y2 - y1)) / line_length_sq))
        
        # Find the closest point on the line segment
        closest_point = [x1 + t * (x2 - x1), y1 + t * (y2 - y1)]
        
        # Return the distance between the point and closest point on the line
        return cls._haversine_distance(point, closest_point)
    
    @classmethod
    def _haversine_distance(cls, coord1: List[float], coord2: List[float]) -> float:
        """Calculate the great circle distance between two points using the Haversine formula"""
        lat1, lon1 = math.radians(coord1[1]), math.radians(coord1[0])
        lat2, lon2 = math.radians(coord2[1]), math.radians(coord2[0])
        
        dlat = lat2 - lat1
        dlon = lon2 - lon1
        
        a = math.sin(dlat/2)**2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon/2)**2
        c = 2 * math.asin(math.sqrt(a))
        
        # Radius of earth in meters
        r = 6371000
        
        return c * r
    
    @classmethod
    def _calculate_confidence(cls, match_percentage: float, trail_coverage: float, path_similarity: float) -> float:
        """Calculate confidence score based on all metrics"""
        # Only consider trails with minimum thresholds
        if (match_percentage < cls.MIN_MATCH_PERCENTAGE or 
            trail_coverage < cls.MIN_TRAIL_COVERAGE or 
            path_similarity < cls.MIN_PATH_SIMILARITY):
            return 0
        
        # Weighted combination of all metrics
        confidence = (
            match_percentage * 0.4 +      # 40% - how much of ride is on trail
            trail_coverage * 0.3 +        # 30% - how much of trail is covered
            path_similarity * 100 * 0.3   # 30% - how similar the paths are
        )
        
        # Apply bonuses for high values
        if match_percentage > 70 and path_similarity > 0.8:
            confidence += 15  # Bonus for high match with good path similarity
        
        if trail_coverage > 60:
            confidence += 5   # Bonus for good trail coverage
        
        # Cap at 100
        return min(100, confidence)
    
    @classmethod
    def get_ride_coordinates_from_ride_data(cls, ride_data: List[Dict]) -> List[List[float]]:
        """Extract coordinates from ride data format"""
        coordinates = []
        
        for point in ride_data:
            if 'coords' in point:
                coords = point['coords']
                if 'longitude' in coords and 'latitude' in coords:
                    coordinates.append([coords['longitude'], coords['latitude']])
        
        return coordinates
    
    @classmethod
    def create_rides_at_trails_entries(cls, ride_id: str, trail_matches: List[Dict[str, Any]], 
                                     confidence_threshold: float = 70.0) -> List[Dict[str, Any]]:
        """Create entries for the rides_at_trails junction table"""
        entries = []
        
        for match in trail_matches:
            if match['confidence'] >= confidence_threshold:
                entries.append({
                    'ride_id': ride_id,
                    'trail_id': match['trail']['id']
                })
        
        return entries