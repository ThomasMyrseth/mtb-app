import os
import logging
from turtle import pos
from typing import List, Dict, Optional, Any

from click import group
from db.createClient import supabase


def removeLikeFromPost(rideId :str, likedByUserId: str):

    try:
        response = supabase.rpc("remove_like", { #will also update totalLikes correctly
            "liked_by_user_id": likedByUserId,
            "liked_post_ride_id": rideId  # Pass as-is, SQL function will handle it
        }).execute()
        return True
    except Exception as e:
        raise Exception(f"Error removing like from ride {rideId} by user {likedByUserId}: {e}")
