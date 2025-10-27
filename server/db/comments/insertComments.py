import os
import logging
from turtle import pos
from typing import List, Dict, Optional, Any

from click import group
from db.createClient import supabase


def insertCommentFor(rideId :str, userId: str, content: str, userName: str):

    try:
        response = supabase.table('comments').insert({
            "ride_id": rideId,
            "user_id": userId,
            "comment": content,
            "user_name": userName
        }).execute()
        data = response.data or []
        return data
    except Exception as e:
        raise Exception(f"Error getting likes for ride {rideId}: {e}")
