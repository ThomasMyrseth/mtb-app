import os
import logging
from turtle import pos
from typing import List, Dict, Optional, Any

from click import group
from db.createClient import supabase


def removeLikeFromPost(rideId :str, likedByUserId: str):

    try:
        response = supabase.table('likes').delete().eq('ride_id', rideId).eq('liked_by', likedByUserId).execute()
        data = response.data or []
        return data
    except Exception as e:
        raise Exception(f"Error removing like from ride {rideId} by user {likedByUserId}: {e}")
