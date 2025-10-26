import os
import logging
from turtle import pos
from typing import List, Dict, Optional, Any

from click import group
from db.createClient import supabase


def getCommentsFor(rideId :str):

    try:
        response = supabase.table('comments').select('*').eq('ride_id', rideId).execute()
        data = response.data or []
        return data
    except Exception as e:
        raise Exception(f"Error getting likes for ride {rideId}: {e}")
