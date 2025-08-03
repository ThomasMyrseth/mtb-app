import os
import logging
from turtle import pos
from typing import List, Dict, Optional, Any

from click import group
from db.createClient import supabase

def getMyRides(user_id: str) -> List[Dict[str, Any]]:
    """
    Fetch all rides for a specific user with their associated images.
    Returns data in Post structure format (same as getLatestPostsOnPlatform).
    
    Args:
        user_id: The ID of the user whose rides to fetch
        
    Returns:
        List of Post dictionaries with nested user, ride, and rideData structure
    """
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
        
        # Add imageUrls to each post
        for post in posts:
            post_user_id = post.get("ride", {}).get("user_id")
            post_id = post.get("ride", {}).get("id")
            if post_user_id and post_id:
                post["imageUrls"] = image_urls_map.get(post_user_id, {}).get(post_id, [])

    return posts


def getLatestPostsOnPlatform(user_id: str, post_offset: int = 0, number_of_posts :int = 100) -> tuple:
    """
    Get the latest public posts on the platform, with user's latest post first.
    
    Args:
        user_id: The ID of the requesting user
        
    Returns:
        Dictionary with myLatestPost and posts arrays
    """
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
        # print(f"{posts[3]['ride_data']}")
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
                post["imageUrls"] = image_urls_map.get(post_user_id, {}).get(post_id, [])
    
    # Add images to user's latest post if it exists
    # Add images to user's latest post if it exists
    if my_latest_post:
        user_ride_id = my_latest_post.get("ride", {}).get("id")
        if user_ride_id:
            # Create the expected dictionary structure
            user_ride_map = {user_id: [user_ride_id]}  
            image_urls_map = getImageUrlsForRides(user_ride_map) 
            my_latest_post["imageUrls"] = image_urls_map.get(user_id, {}).get(user_ride_id, []) 


    return my_latest_post, posts


def getImageUrlsForRides(user_id_ride_ids: Dict[str, List[str]]) -> Dict[str, Dict[str, List[str]]]:
    """
    Get public URLs for images associated with rides.
    
    Args:
        user_id_ride_ids: Dictionary mapping user IDs to lists of ride IDs
        
    Returns:
        Nested dictionary: {user_id: {ride_id: [image_urls]}}
    """
    BUCKET_NAME = os.getenv("SUPABASE_RIDE_STORAGE_BUCKET", "ride-images")
    all_user_ride_images = {}
    
    for user_id, ride_ids in user_id_ride_ids.items():
        if not user_id:
            continue
            
        user_ride_images = {}
        
        for ride_id in ride_ids:
            if not ride_id:
                continue
                
            folder = f"{user_id}/{ride_id}"
            ride_images = []
            
            try:
                files_response = supabase.storage.from_(BUCKET_NAME).list(folder)
                files = files_response if isinstance(files_response, list) else []
                
                for file_obj in files:
                    if isinstance(file_obj, dict) and 'name' in file_obj:
                        path = f"{folder}/{file_obj['name']}"
                        try:
                            url_response = supabase.storage.from_(BUCKET_NAME).get_public_url(path)
                            url = url_response.get("publicURL") if isinstance(url_response, dict) else None
                            if url:
                                ride_images.append(url)
                        except Exception as e:
                            logging.warning(f"Error getting public URL for {path}: {e}")
                            
            except Exception as e:
                logging.error(f"Error listing files for ride {ride_id}, user {user_id}: {e}")
            
            user_ride_images[ride_id] = ride_images

        all_user_ride_images[user_id] = user_ride_images
    
    return all_user_ride_images

def getAllRidesEver():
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