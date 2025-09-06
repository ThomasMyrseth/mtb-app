import os
import logging
from turtle import pos
from typing import List, Dict, Optional, Any
import uuid

from click import group
from db.createClient import supabase


def addLikeToPost(rideId :str, likedByUserId: str):

    try:
        response = supabase.table('likes').insert({'id': str(uuid.uuid4()),'ride_id': rideId, 'liked_by': likedByUserId}).execute()
        data = response.data or []
        return data
    except Exception as e:
        raise Exception(f"Error adding like to ride {rideId} by user {likedByUserId}: {e}")

