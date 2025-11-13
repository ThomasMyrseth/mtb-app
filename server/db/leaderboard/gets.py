import os
import logging
from typing import List, Dict, Optional, Any, Tuple

from db.createClient import supabase


def getLeaderboardEntries(trailId: str, limit: int, user_id: str) -> Tuple[List[Dict], Optional[Dict]]:
    """
    Get leaderboard entries for a trail and the requesting user's position.
    
    Returns:
        Tuple containing:
        - leaderboard: List of top entries
        - user_entry: User's entry or None if not found
    """
    try:
        response = supabase.rpc(
            'get_trail_leaderboard', 
            {
                'trail_id': trailId, 
                'max_limit': limit, 
                'user_id': user_id
            }
        ).execute()
        
        # Extract the result from the response
        if response.data and len(response.data) > 0:
            print(response.data)
            result = response.data[0].get('get_trail_leaderboard', {})
            leaderboard = result.get('leaderboard', [])
            user_entry = result.get('user_entry', None)
            return leaderboard, user_entry
        else:
            return [], None
            
    except Exception as e:
        raise Exception(f"Error getting leaderboard for trail {trailId}: {e}")

