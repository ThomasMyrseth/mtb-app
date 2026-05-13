def downsample_coords(coords: list, min_dist_deg: float = 0.00009) -> list:
    """Distance-based downsample for [lng, lat] coordinate pairs.
    Keeps a point only when it moves > min_dist_deg from the last kept point.
    0.00009° ≈ 10 m. Always includes the last point."""
    if not coords:
        return coords
    result = [coords[0]]
    for c in coords[1:]:
        last = result[-1]
        if abs(c[0] - last[0]) > min_dist_deg or abs(c[1] - last[1]) > min_dist_deg:
            result.append(c)
    if result[-1] != coords[-1]:
        result.append(coords[-1])
    return result


def downsample_ride_data(points: list, min_dist_deg: float = 0.00009) -> list:
    """Distance-based downsample for ride data dicts with latitude/longitude keys."""
    if not points:
        return points
    result = [points[0]]
    for p in points[1:]:
        last = result[-1]
        if (abs(p.get("latitude", 0) - last.get("latitude", 0)) > min_dist_deg or
                abs(p.get("longitude", 0) - last.get("longitude", 0)) > min_dist_deg):
            result.append(p)
    if result[-1] is not points[-1]:
        result.append(points[-1])
    return result


def simplify_for_storage(points: list) -> list:
    """Downsample and keep only the fields needed by FeedMapView and RideChart."""
    return [
        {
            "latitude":   p.get("latitude"),
            "longitude":  p.get("longitude"),
            "altitude":   p.get("altitude"),
            "speed":      p.get("speed", 0),
            "heart_rate": p.get("heart_rate") or p.get("heartRate"),
            "timestamp":  p.get("timestamp"),
        }
        for p in downsample_ride_data(points)
    ]
