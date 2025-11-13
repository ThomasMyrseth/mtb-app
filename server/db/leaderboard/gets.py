import os
import logging
from typing import List, Dict, Optional, Any, Tuple

from db.createClient import supabase


def getLeaderboardEntries(trailId: str, limit: int, user_id: str) -> Dict:
    """
    Get leaderboard data for a trail.

    Returns:
        Dict containing:
        - trail: Trail object
        - my_entry: User's best Post on this trail (or None)
        - my_position: User's position on the leaderboard (or None)
        - top_entries: List of top Post entries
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
            return result
        else:
            # Return empty structure if no data
            return {
                'trail': None,
                'my_entry': None,
                'my_position': None,
                'top_entries': []
            }

    except Exception as e:
        raise Exception(f"Error getting leaderboard for trail {trailId}: {e}")

