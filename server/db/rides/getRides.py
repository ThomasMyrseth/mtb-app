import logging
from typing import List, Dict, Any
from db.createClient import get_supabase
from db.user.userStats import getUsersStats
def getMyRides(user_id: str) -> List[Dict[str, Any]]:
    """
    Fetch all rides for a specific user with their associated images.
    Returns data in Post structure format (same as getLatestPostsOnPlatform).
    
    Args:
        user_id: The ID of the user whose rides to fetch
        
    Returns:
        List of Post dictionaries with nested user, ride, and rideData structure
    """

    supabase = get_supabase()
    
    try:
        resp = supabase.rpc('get_my_posts', {'input_user_id': user_id, 'number_of_posts': 20, 'post_offset': 0}).execute()
        posts = resp.data or []
    except Exception as e:
        logging.error(f"Error retrieving rides for user {user_id}: {e}")
        return []

    # Add image URLs to each post
    if posts:
        # Collect all the ride IDs from the posts
        user_ride_map = {}  # {"user_id": [ride_id1, ride_id2, ...]}
        for post in posts:
            # Extract from nested structure (same as getLatestPostsOnPlatform)
            post_user_id = post.get("ride", {}).get("user_id")
            post_id = post.get("ride", {}).get("id")
            
            if post_user_id and post_id:
                if post_user_id not in user_ride_map:
                    user_ride_map[post_user_id] = []
                user_ride_map[post_user_id].append(post_id)
        
        # Get all the imageUrls for the rides
        image_urls_map = getImageUrlsForRides(user_ride_map)  # {user_id: {ride_id: [image_urls]}}
        
        # Get user stats (streaks, badges)
        user_ids = list(user_ride_map.keys())
        user_stats_map = getUsersStats(user_ids)
        
        # Add imageUrls to each post
        for post in posts:
            post_user_id = post.get("ride", {}).get("user_id")
            post_id = post.get("ride", {}).get("id")
            if post_user_id and post_id:
                post["ride"]["imageUrls"] = image_urls_map.get(post_user_id, {}).get(post_id, [])
                
            # Add user stats
            if "user" not in post or not post["user"]:
                post["user"] = {"id": post_user_id}
            
            if post_user_id and post_user_id in user_stats_map:
                post["user"].update(user_stats_map[post_user_id])

    return posts


def getUserPublicRides(target_user_id: str) -> List[Dict[str, Any]]:
    """
    Fetch all public rides for a specific user (for viewing their profile).
    This is different from getMyRides as it gets rides for any user, not just the current logged-in user.
    
    Args:
        target_user_id: The ID of the user whose public rides to fetch
        
    Returns:
        List of Post dictionaries with nested user, ride, and rideData structure
    """
    supabase = get_supabase()   
    try:
        # Use the same RPC function but for the target user
        resp = supabase.rpc('get_my_posts', {'input_user_id': target_user_id.lower(), 'number_of_posts': 20, 'post_offset': 0}).execute()
        posts = resp.data or []
    except Exception as e:
        logging.error(f"Error retrieving public rides for user {target_user_id}: {e}")
        return []

    # Add image URLs to each post (same logic as getMyRides)
    if posts:
        # Collect all the ride IDs from the posts
        user_ride_map = {}  # {"user_id": [ride_id1, ride_id2, ...]}
        for post in posts:
            # Extract from nested structure
            post_user_id = post.get("ride", {}).get("user_id")
            post_id = post.get("ride", {}).get("id")
            
            if post_user_id and post_id:
                if post_user_id not in user_ride_map:
                    user_ride_map[post_user_id] = []
                user_ride_map[post_user_id].append(post_id)
        
        # Get all the imageUrls for the rides
        image_urls_map = getImageUrlsForRides(user_ride_map)  # {user_id: {ride_id: [image_urls]}}
        
        # Get user stats (streaks, badges)
        user_ids = list(user_ride_map.keys())
        user_stats_map = getUsersStats(user_ids)

        # Add imageUrls to each post
        for post in posts:
            post_user_id = post.get("ride", {}).get("user_id")
            post_id = post.get("ride", {}).get("id")
            if post_user_id and post_id:
                post["ride"]["imageUrls"] = image_urls_map.get(post_user_id, {}).get(post_id, [])
                
            # Add user stats
            if "user" not in post or not post["user"]:
                post["user"] = {"id": post_user_id}
            
            if post_user_id and post_user_id in user_stats_map:
                post["user"].update(user_stats_map[post_user_id])

    return posts


def getFriendsPostsForUser(user_id: str, post_offset: int = 0, number_of_posts: int = 100) -> tuple:
    """
    Get posts from users that the current user is following (friends feed).
    Uses the get_friends_feed RPC function for efficient database-level filtering.

    Args:
        user_id: The ID of the requesting user
        post_offset: Pagination offset
        number_of_posts: Number of posts to fetch

    Returns:
        Tuple of (myLatestPost, friendsPosts)
    """
    supabase = get_supabase()

    # Get user's latest public ride
    my_latest_post = None
    try:
        resp = supabase.rpc('get_my_latest_post', {'user_id': user_id}).execute()
        my_latest_post = resp.data if resp.data else None
    except Exception as e:
        logging.error(f"Error retrieving latest ride for user {user_id}: {e}")

    # Get friends feed using efficient RPC function
    friends_posts = []
    try:
        resp = supabase.rpc('get_friends_feed', {
            'input_user_id': user_id,
            'number_of_posts': number_of_posts,
            'post_offset': post_offset
        }).execute()
        friends_posts = resp.data or []
        logging.info(f"Retrieved {len(friends_posts)} friends posts for user {user_id}")
    except Exception as e:
        logging.error(f"Error retrieving friends feed for user {user_id}: {e}")

    # Add image URLs to posts
    if friends_posts:
        # Collect all the userIds from the posts
        user_ride_map = {}  # {"user_id": [ride_id1, ride_id2, ...]}
        for post in friends_posts:
            # Extract from nested structure
            post_user_id = post.get("ride", {}).get("user_id")
            post_id = post.get("ride", {}).get("id")

            if post_user_id and post_id:
                if post_user_id not in user_ride_map:
                    user_ride_map[post_user_id] = []
                user_ride_map[post_user_id].append(post_id)

        # Get all the imageUrls for the rides
        image_urls_map = getImageUrlsForRides(user_ride_map)

        # Get user stats (streaks, badges)
        user_ids = list(user_ride_map.keys())
        user_stats_map = getUsersStats(user_ids)

        # Add imageUrls to each post
        for post in friends_posts:
            post_user_id = post.get("ride", {}).get("user_id")
            post_id = post.get("ride", {}).get("id")
            if post_user_id and post_id:
                post["ride"]["imageUrls"] = image_urls_map.get(post_user_id, {}).get(post_id, [])

            # Add user stats
            if "user" not in post or not post["user"]:
                post["user"] = {"id": post_user_id}
            
            if post_user_id and post_user_id in user_stats_map:
                post["user"].update(user_stats_map[post_user_id])

    # Add image URLs to user's latest post
    if my_latest_post:
        user_ride_id = my_latest_post.get("ride", {}).get("id")
        if user_ride_id:
            # Create the expected dictionary structure
            user_ride_map_latest = {user_id: [user_ride_id]}
            image_urls_map = getImageUrlsForRides(user_ride_map_latest)
            my_latest_post["ride"]["imageUrls"] = image_urls_map.get(user_id, {}).get(user_ride_id, [])
            
            # Fetch stats for latest post user
            latest_stats = getUsersStats([user_id])
            if "user" not in my_latest_post or not my_latest_post["user"]:
                my_latest_post["user"] = {"id": user_id}
            if user_id in latest_stats:
                my_latest_post["user"].update(latest_stats[user_id])

    return my_latest_post, friends_posts


def getLatestPostsOnPlatform(user_id: str, post_offset: int = 0, number_of_posts :int = 100) -> tuple:
    """
    Get the latest public posts on the platform, with user's latest post first.
    
    Args:
        user_id: The ID of the requesting user
        
    Returns:
        Dictionary with myLatestPost and posts arrays
    """
    supabase = get_supabase()
    # Step 1: Get user's latest public ride
    my_latest_post = None
    try:
        resp = supabase.rpc('get_my_latest_post', {'user_id': user_id}).execute()
        my_latest_post = resp.data if resp.data else None
    except Exception as e:
        logging.error(f"Error retrieving latest ride for user {user_id}: {e}")

    # Step 2: Get latest public rides from platform
    posts = []
    try:
        resp = supabase.rpc('get_latest_posts', {'number_of_posts': number_of_posts, 'post_offset': post_offset}).execute()
        posts = resp.data or []
        print(f"Retrieved {len(posts)} posts from platform")
    except Exception as e:
        logging.error(f"Error retrieving platform posts: {e}")

    # Step 3: Add image URLs to posts
    if posts:
        # Collect all the userIds from the posts - FIXED LINE
        user_ride_map = {}  # {"user_id": [ride_id1, ride_id2, ...]}
        for post in posts:
            # Extract from nested structure
            post_user_id = post.get("ride", {}).get("user_id")  # CHANGED
            post_id = post.get("ride", {}).get("id")            # CHANGED
            
            if post_user_id and post_id:
                if post_user_id not in user_ride_map:
                    user_ride_map[post_user_id] = []
                user_ride_map[post_user_id].append(post_id)
        
        # Get all the imageUrls for the rides
        image_urls_map = getImageUrlsForRides(user_ride_map)  # {user_id: {ride_id: [image_urls]}}
        
        # Add imageUrls to each post
        for post in posts:
            post_user_id = post.get("ride", {}).get("user_id")  # CHANGED
            post_id = post.get("ride", {}).get("id")            # CHANGED
            if post_user_id and post_id:
                post["ride"]["imageUrls"] = image_urls_map.get(post_user_id, {}).get(post_id, [])
    
    # Add imageUrls to user's latest post if it exists
    # Add imageUrls to user's latest post if it exists
    if my_latest_post:
        user_ride_id = my_latest_post.get("ride", {}).get("id")
        if user_ride_id:
            # Create the expected dictionary structure
            user_ride_map = {user_id: [user_ride_id]}  
            image_urls_map = getImageUrlsForRides(user_ride_map) 
            my_latest_post["ride"]["imageUrls"] = image_urls_map.get(user_id, {}).get(user_ride_id, []) 


    return my_latest_post, posts


def getImageUrlsForRides(user_id_ride_ids: Dict[str, List[str]]) -> Dict[str, Dict[str, List[str]]]:
    """
    Get image URLs for rides from the database.
    
    Args:
        user_id_ride_ids: Dictionary mapping user IDs to lists of ride IDs
        
    Returns:
        Nested dictionary: {user_id: {ride_id: [image_urls]}}
    """
    supabase = get_supabase()
    all_user_ride_images = {}
    
    # Collect all ride IDs
    all_ride_ids = []
    for ride_ids in user_id_ride_ids.values():
        all_ride_ids.extend(ride_ids)
    
    if not all_ride_ids:
        return all_user_ride_images
    
    try:
        # Query database for all ride images in one go
        response = supabase.table('ride').select('id, user_id, images').in_('id', all_ride_ids).execute()
        rides_data = response.data or []
        
        # Build the nested structure
        for ride_data in rides_data:
            user_id = ride_data.get('user_id')
            ride_id = ride_data.get('id')
            images = ride_data.get('images', [])
            
            if user_id and ride_id:
                if user_id not in all_user_ride_images:
                    all_user_ride_images[user_id] = {}
                all_user_ride_images[user_id][ride_id] = images if isinstance(images, list) else []
                
    except Exception as e:
        logging.error(f"Error fetching image URLs from database: {e}")
    
    return all_user_ride_images

def getAllRidesEver():
    supabase = get_supabase()
    try:
        # Get all points ordered by ride_id
        resp = supabase.table('ride_data').select('*').order('ride_id, timestamp').execute()
        
        # Group in Python
        from collections import defaultdict
        grouped = defaultdict(list)
        for point in resp.data:
            grouped[point['ride_id']].append(point)
            
        return dict(grouped)
    except Exception as e:
        logging.error(f"Error grouping rides: {e}")
        return {}
    

def get_rides_for_heatmap(lng: float, lat: float, distance: float, limit: int = 50) -> List[Dict]:
    """
    Lightweight ride data for heatmap visualization.
    Returns only ride_id and coordinates with speed - no user info or trails.
    Server-side downsampling (every 5th point) to reduce payload size.

    Args:
        lng: Longitude of the center point
        lat: Latitude of the center point
        distance: Distance in meters
        limit: Maximum number of rides to return (default 50)

    Returns:
        List of dicts with ride_id and coordinates [[lng, lat, speed], ...]
    """
    supabase = get_supabase()
    try:
        # Use existing RPC but limit results
        result = supabase.rpc('get_rides_within_distance', {
            'start_lat': lat,
            'start_lng': lng,
            'distance_meters': distance
        }).limit(limit).execute()

        rides = []
        for raw in result.data or []:
            ride_data = raw.get('ride_data', [])

            # Downsample and extract only needed fields (every 5th point)
            downsampled = []
            for i, point in enumerate(ride_data):
                if i % 5 == 0:
                    lng_val = point.get('longitude')
                    lat_val = point.get('latitude')
                    speed = point.get('speed', 0)
                    if lng_val is not None and lat_val is not None:
                        downsampled.append([lng_val, lat_val, speed])

            if downsampled:
                rides.append({
                    'ride_id': raw['id'],
                    'coordinates': downsampled  # [[lng, lat, speed], ...]
                })

        return rides

    except Exception as e:
        logging.error(f"Error getting heatmap rides: {e}")
        return []


def get_public_rides_within_distance(lng: float, lat: float, distance: float) -> List[Dict]:
    """
    Fetch public rides within a certain distance from a point.
    Returns data in Post structure format (matching Swift Post model).

    Args:
        lng: Longitude of the center point
        lat: Latitude of the center point
        distance: Distance in meters
    """
    supabase = get_supabase()
    try:
        # Call the PostGIS function for spatial query
        result = supabase.rpc('get_rides_within_distance', {
            'start_lat': lat,
            'start_lng': lng,
            'distance_meters': distance
        }).execute()

        raw_rides = result.data if result.data else []

        user_ids = []
        for raw_ride in raw_rides:
            user_id = raw_ride.get("user_id")
            if user_id and user_id not in user_ids:
                user_ids.append(user_id)
        
        user_stats_map = getUsersStats(user_ids)

        # Transform to Post structure
        posts = []
        for raw_ride in raw_rides:
            # Extract ride fields
            ride = {
                "id": raw_ride.get("id"),
                "user_id": raw_ride.get("user_id"),
                "title": raw_ride.get("title"),
                "description": raw_ride.get("description"),
                "location": raw_ride.get("location"),
                "distance": raw_ride.get("distance"),
                "top_speed": raw_ride.get("top_speed"),
                "likes": raw_ride.get("likes"),
                "is_public": raw_ride.get("is_public"),
                "started_at": raw_ride.get("started_at"),
                "ended_at": raw_ride.get("ended_at"),
                "created_at": raw_ride.get("created_at"),
                "imageUrls": raw_ride.get("images") or []
            }

            # Get user info
            user_id = raw_ride.get("user_id")
            user = {"id": user_id}
            try:
                user_resp = supabase.table("users").select("*").eq("id", user_id).single().execute()
                if user_resp.data:
                    user = user_resp.data
            except Exception as e:
                logging.error(f"Error fetching user {user_id}: {e}")

            if user_id in user_stats_map:
                user.update(user_stats_map[user_id])
                
            # Get trails for this ride
            trails = []
            try:
                trails_resp = supabase.table("rides_at_trails").select("trail_id").eq("ride_id", ride["id"]).execute()
                trail_ids = [t["trail_id"] for t in (trails_resp.data or [])]
                if trail_ids:
                    trails_data = supabase.table("trails").select("*").in_("id", trail_ids).execute()
                    trails = trails_data.data or []
            except Exception as e:
                logging.error(f"Error fetching trails for ride {ride['id']}: {e}")

            # Build Post structure
            post = {
                "ride": ride,
                "ride_data": raw_ride.get("ride_data") or [],
                "trails": trails,
                "total_likes": raw_ride.get("likes") or 0,
                "user": user
            }
            posts.append(post)

        return posts

    except Exception as e:
        import logging
        import traceback
        logging.error(f"[getRides.py] Error details: {e}", exc_info=True)
        print(f"🔴 [getRides.py] CRITICAL ERROR:")
        traceback.print_exc()
        print(f"Error getting rides within distance: {e}")
        return []
    