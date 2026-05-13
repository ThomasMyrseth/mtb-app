import logging
import psycopg2.extras
from typing import List, Dict, Any, Tuple, Optional
from db.pgClient import get_pg_connection
from db.createClient import get_supabase
from db.user.userStats import getUsersStats
from db.rides import feedQueries


def _enrich_with_user_stats(posts: list) -> list:
    """Merge computed user stats (streak, badges, etc.) into each post's user dict."""
    user_ids = list({p["user"]["id"] for p in posts if p.get("user", {}).get("id")})
    if not user_ids:
        return posts
    user_stats_map = getUsersStats(user_ids)
    for post in posts:
        uid = post.get("user", {}).get("id")
        if uid and uid in user_stats_map:
            post["user"].update(user_stats_map[uid])
    return posts


def getMyRides(user_id: str) -> List[Dict[str, Any]]:
    posts = feedQueries.fetch_my_posts(user_id, limit=20)
    return _enrich_with_user_stats(posts)


def getUserPublicRides(target_user_id: str) -> List[Dict[str, Any]]:
    posts = feedQueries.fetch_public_user_posts(target_user_id, limit=20)
    return _enrich_with_user_stats(posts)


def getFriendsPostsForUser(user_id: str, post_offset: int = 0, number_of_posts: int = 100) -> Tuple[Optional[Dict], List[Dict]]:
    my_latest_post = feedQueries.fetch_my_latest_post(user_id)
    friends_posts = feedQueries.fetch_friends_posts(user_id, limit=number_of_posts, offset=post_offset)
    _enrich_with_user_stats(friends_posts)
    if my_latest_post:
        _enrich_with_user_stats([my_latest_post])
    return my_latest_post, friends_posts


def getLatestPostsOnPlatform(user_id: str, post_offset: int = 0, number_of_posts: int = 100) -> Tuple[Optional[Dict], List[Dict]]:
    my_latest_post = feedQueries.fetch_my_latest_post(user_id)
    posts = feedQueries.fetch_latest_posts(limit=number_of_posts, offset=post_offset)
    if my_latest_post:
        _enrich_with_user_stats([my_latest_post])
    return my_latest_post, posts


def getAllRidesEver(limit: int = 100, offset: int = 0) -> Dict[str, Any]:
    try:
        with get_pg_connection() as conn:
            with conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
                cur.execute(
                    "SELECT id::text, simplified_ride_data FROM ride "
                    "WHERE simplified_ride_data IS NOT NULL LIMIT %s OFFSET %s",
                    (limit, offset)
                )
                rows = cur.fetchall()
        return {row['id']: row['simplified_ride_data'] for row in rows}
    except Exception as e:
        logging.error(f"Error retrieving all rides: {e}")
        return {}


def getImageUrlsForRides(user_id_ride_ids: Dict[str, List[str]]) -> Dict[str, Dict[str, List[str]]]:
    supabase = get_supabase()
    all_user_ride_images = {}

    all_ride_ids = []
    for ride_ids in user_id_ride_ids.values():
        all_ride_ids.extend(ride_ids)

    if not all_ride_ids:
        return all_user_ride_images

    try:
        response = supabase.table('ride').select('id, user_id, images').in_('id', all_ride_ids).execute()
        rides_data = response.data or []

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


def get_rides_for_heatmap(lng: float, lat: float, distance: float, limit: int = 50) -> List[Dict]:
    supabase = get_supabase()
    try:
        result = supabase.rpc('get_rides_within_distance', {
            'start_lat': lat,
            'start_lng': lng,
            'distance_meters': distance
        }).limit(limit).execute()

        rides = []
        for raw in result.data or []:
            ride_data = raw.get('ride_data', [])

            downsampled = []
            for i, point in enumerate(ride_data):
                if i % 5 == 0:
                    lng_val = point.get('longitude')
                    lat_val = point.get('latitude')
                    speed = point.get('speed', 0)
                    if lng_val is not None and lat_val is not None:
                        downsampled.append([lng_val, lat_val, speed])

            if downsampled:
                rides.append({
                    'ride_id': raw['id'],
                    'coordinates': downsampled
                })

        return rides

    except Exception as e:
        logging.error(f"Error getting heatmap rides: {e}")
        return []


def get_public_rides_within_distance(lng: float, lat: float, distance: float) -> List[Dict]:
    supabase = get_supabase()
    try:
        result = supabase.rpc('get_rides_within_distance', {
            'start_lat': lat,
            'start_lng': lng,
            'distance_meters': distance
        }).execute()

        raw_rides = result.data if result.data else []

        user_ids = []
        for raw_ride in raw_rides:
            user_id = raw_ride.get("user_id")
            if user_id and user_id not in user_ids:
                user_ids.append(user_id)

        user_stats_map = getUsersStats(user_ids)

        posts = []
        for raw_ride in raw_rides:
            ride = {
                "id": raw_ride.get("id"),
                "user_id": raw_ride.get("user_id"),
                "title": raw_ride.get("title"),
                "description": raw_ride.get("description"),
                "location": raw_ride.get("location"),
                "distance": raw_ride.get("distance"),
                "top_speed": raw_ride.get("top_speed"),
                "likes": raw_ride.get("likes"),
                "is_public": raw_ride.get("is_public"),
                "started_at": raw_ride.get("started_at"),
                "ended_at": raw_ride.get("ended_at"),
                "created_at": raw_ride.get("created_at"),
                "imageUrls": raw_ride.get("images") or []
            }

            user_id = raw_ride.get("user_id")
            user = {"id": user_id}
            try:
                user_resp = supabase.table("users").select("*").eq("id", user_id).single().execute()
                if user_resp.data:
                    user = user_resp.data
            except Exception as e:
                logging.error(f"Error fetching user {user_id}: {e}")

            if user_id in user_stats_map:
                user.update(user_stats_map[user_id])

            trails = []
            try:
                trails_resp = supabase.table("rides_at_trails").select("trail_id").eq("ride_id", ride["id"]).execute()
                trail_ids = [t["trail_id"] for t in (trails_resp.data or [])]
                if trail_ids:
                    trails_data = supabase.table("trails").select("*").in_("id", trail_ids).execute()
                    trails = trails_data.data or []
            except Exception as e:
                logging.error(f"Error fetching trails for ride {ride['id']}: {e}")

            posts.append({
                "ride": ride,
                "ride_data": raw_ride.get("ride_data") or [],
                "trails": trails,
                "total_likes": raw_ride.get("likes") or 0,
                "user": user
            })

        return posts

    except Exception as e:
        import traceback
        logging.error(f"[getRides.py] Error details: {e}", exc_info=True)
        traceback.print_exc()
        return []
