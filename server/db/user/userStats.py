import logging
from typing import List, Dict, Any
from db.createClient import get_supabase
from datetime import datetime, timezone, timedelta
import collections

def getUsersStats(user_ids: List[str]) -> Dict[str, Dict[str, Any]]:
    """
    Calculates streak, yearly rides, and badges for each user.
    Args:
        user_ids: List of user IDs.
    Returns:
        Dictionary mapping user_id to a dict of stats: {"streak": Int, "yearly_rides": Int, "badges": [String]}
    """
    if not user_ids:
        return {}

    supabase = get_supabase()
    stats_map = {}
    
    # Initialize response map
    for uid in user_ids:
        stats_map[uid] = {
            "streak": 0,
            "yearly_rides": 0,
            "badges": []
        }

    try:
        # Fetch started_at dates for all rides associated with these users
        # For simplicity, we only select started_at and user_id. We fetch all for streaks limit isn't used
        # Ordered by started_at descending so we can easily calculate streaks backwards from today
        res = supabase.table('ride') \
            .select('user_id, started_at') \
            .in_('user_id', user_ids) \
            .order('started_at', desc=True) \
            .execute()
            
        data = res.data or []
        
        user_rides_dates = collections.defaultdict(list)
        for row in data:
            uid = row.get('user_id')
            started_at_str = row.get('started_at')
            if uid and started_at_str:
                # parse the ISO string. e.g. "2026-02-07T18:29:46+00:00"
                try:
                    dt = datetime.fromisoformat(started_at_str).astimezone(timezone.utc)
                    # Use local date of the user if possible, but for simplicity we use UTC date
                    user_rides_dates[uid].append(dt.date())
                except Exception as e:
                    logging.error(f"Error parsing date {started_at_str} for user {uid}: {e}")

        today = datetime.now(timezone.utc).date()
        yesterday = today - timedelta(days=1)
        current_year = today.year

        for uid, dates in user_rides_dates.items():
            if not dates:
                continue

            # 1. Calculate yearly rides
            yearly_rides = sum(1 for d in dates if d.year == current_year)
            
            # 2. Calculate current streak
            # Sort unique dates descending
            unique_dates = sorted(list(set(dates)), reverse=True)
            
            streak = 0
            if unique_dates:
                first_date = unique_dates[0]
                # A streak is active if the user rode today or yesterday.
                if first_date == today or first_date == yesterday:
                    streak = 1
                    current_date_in_streak = first_date
                    for next_date in unique_dates[1:]:
                        if next_date == current_date_in_streak - timedelta(days=1):
                            streak += 1
                            current_date_in_streak = next_date
                        else:
                            break # Streak broken
            
            # 3. Assign Badges
            badges = []
            if streak >= 3:
                badges.append("🔥") # 3 day streak
            if streak >= 7:
                badges.append("🌋") # 7 day streak
            if streak >= 30:
                badges.append("☄️") # 30 day streak
            
            if yearly_rides >= 10:
                badges.append("🎖️")
            if yearly_rides >= 50:
                badges.append("🏆")
            if yearly_rides >= 100:
                badges.append("🐐")

            stats_map[uid] = {
                "streak": streak,
                "yearly_rides": yearly_rides,
                "badges": badges
            }

    except Exception as e:
        logging.error(f"Error fetching stats for users {user_ids}: {e}")

    return stats_map
