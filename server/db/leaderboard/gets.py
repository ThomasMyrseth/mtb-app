from typing import Dict, Optional

from db.createClient import get_supabase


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
    supabase = get_supabase()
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
        import logging
        import traceback
        logging.error(f"[gets.py] Error details: {e}", exc_info=True)
        print(f"🔴 [gets.py] CRITICAL ERROR:")
        traceback.print_exc()
        raise Exception(f"Error getting leaderboard for trail {trailId}: {e}")


def getLeaderboardViewForUser(userId: str, limit: int, trail_id: Optional[str] = None) -> Dict:
    """
    Get leaderboard view for a specific user on a specific trail.

    Args:
        userId: The user's ID
        limit: Maximum number of top rides to return
        trail_id: UUID of the trail (required)

    Returns:
        Dict containing:
        - trail: Trail object
        - rides: List of top Post entries for this trail
        - my_ride: User's best Post on this trail (or None)
        - my_position: User's position on the leaderboard (or None)
        - best_time_ms: Best time on this trail in milliseconds (or None)
        - best_time_ride_id: Ride ID of the best time (or None)
        - my_time_ms: User's best time in milliseconds (or None)
    """
    supabase = get_supabase()
    if not trail_id:
        raise ValueError("trail_id is required for getLeaderboardViewForUser")

    try:
        response = supabase.rpc(
            'get_leaderboard_view_for_user',
            {
                'p_user_id': userId,
                'p_trail_id': trail_id,
                'max_limit': limit
            }
        ).execute()

        # Extract the result from the response
        if response.data:
            return response.data
        else:
            # Return empty structure if no data
            return {
                'trail': None,
                'rides': [],
                'my_ride': None,
                'my_position': None,
                'best_time_ms': None,
                'best_time_ride_id': None,
                'my_time_ms': None
            }

    except Exception as e:
        import logging
        import traceback
        logging.error(f"[gets.py] Error details: {e}", exc_info=True)
        print(f"🔴 [gets.py] CRITICAL ERROR:")
        traceback.print_exc()
        raise Exception(f"Error getting leaderboard view for user {userId} on trail {trail_id}: {e}")

