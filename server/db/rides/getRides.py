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
                post["ride"]["imageUrls"] = image_urls_map.get(post_user_id, {}).get(post_id, [])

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
    try:
        # Use the same RPC function but for the target user
        resp = supabase.rpc('get_my_posts', {'input_user_id': target_user_id, 'number_of_posts': 20, 'post_offset': 0}).execute()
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
        
        # Add imageUrls to each post
        for post in posts:
            post_user_id = post.get("ride", {}).get("user_id")
            post_id = post.get("ride", {}).get("id")
            if post_user_id and post_id:
                post["ride"]["imageUrls"] = image_urls_map.get(post_user_id, {}).get(post_id, [])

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
        print(f"Retrieved {len(posts)} posts from platform")
        print(f"First post: {posts[0] if posts else 'No posts'}")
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
    
    # Add images to user's latest post if it exists
    # Add images to user's latest post if it exists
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