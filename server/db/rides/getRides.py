import logging
import uuid
from typing import List, Dict, Any, Tuple, Optional
from sqlalchemy import select, text
from sqlalchemy.orm import Session

from db.user.getUser import getUsersStats
from db.rides import feedQueries
from db.rides.database import Ride
from .schema import RideSchema, PostSchema


def _enrich_with_user_stats(session: Session, posts: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    user_ids = list({str(post.get("user", {}).get("id")) for post in posts if post.get("user", {}).get("id")})
    if not user_ids:
        return posts
    stats_list = getUsersStats(session, user_ids)
    stats_map = {str(stat.user_id): stat for stat in stats_list}
    for post in posts:
        user_id = str(post.get("user", {}).get("id", ""))
        if user_id in stats_map:
            post["user"].update(stats_map[user_id].model_dump(exclude={"user_id"}))
    return posts


def getMyRides(session: Session, user_id: str) -> List[PostSchema]:
    posts = feedQueries.fetch_my_posts(session, user_id, limit=20)
    return _enrich_with_user_stats(session, posts)


def getUserPublicRides(session: Session, target_user_id: str) -> List[PostSchema]:
    posts = feedQueries.fetch_public_user_posts(session, target_user_id, limit=20)
    return _enrich_with_user_stats(session, posts)


def getFriendsPostsForUser(session: Session, user_id: str, post_offset: int = 0, number_of_posts: int = 100) -> Tuple[Optional[PostSchema], List[PostSchema]]:
    my_latest_post = feedQueries.fetch_my_latest_post(session, user_id)
    friends_posts = feedQueries.fetch_friends_posts(session, user_id, limit=number_of_posts, offset=post_offset)
    _enrich_with_user_stats(session, friends_posts)
    if my_latest_post:
        _enrich_with_user_stats(session, [my_latest_post])
    return my_latest_post, friends_posts


def getLatestPostsOnPlatform(session: Session, user_id: str, post_offset: int = 0, number_of_posts: int = 100) -> Tuple[Optional[PostSchema], List[PostSchema]]:
    my_latest_post = feedQueries.fetch_my_latest_post(session, user_id)
    posts = feedQueries.fetch_latest_posts(session, limit=number_of_posts, offset=post_offset)
    if my_latest_post:
        _enrich_with_user_stats(session, [my_latest_post])
    return my_latest_post, posts


def getAllRidesEver(session: Session, limit: int = 100, offset: int = 0) -> List[RideSchema]:
    try:
        rows = session.execute(
            select(Ride.id, Ride.simplified_ride_data)
            .where(Ride.simplified_ride_data.isnot(None))
            .limit(limit)
            .offset(offset)
        ).all()
        return [RideSchema(id=row.id, simplified_ride_data=row.simplified_ride_data) for row in rows]
    except Exception as e:
        logging.error(f"Error retrieving all rides: {e}")
        return {}


def getImageUrlsForRides(session: Session, user_id_ride_ids: Dict[str, List[str]]) -> Dict[str, Dict[str, List[str]]]:
    all_ride_ids = [uuid.UUID(rid) for ids in user_id_ride_ids.values() for rid in ids]
    if not all_ride_ids:
        return {}
    try:
        rows = session.execute(
            select(Ride.id, Ride.user_id, Ride.images).where(Ride.id.in_(all_ride_ids))
        ).all()
        result: Dict[str, Dict[str, List[str]]] = {}
        for row in rows:
            uid, rid = str(row.user_id), str(row.id)
            if uid and rid:
                result.setdefault(uid, {})[rid] = row.images or []
        return result
    except Exception as e:
        logging.error(f"Error fetching image URLs from database: {e}")
        return {}


def get_rides_for_heatmap(session: Session, lng: float, lat: float, distance: float, limit: int = 50) -> List[Dict]:
    try:
        rows = session.execute(
            text("""
                SELECT id::text, simplified_ride_data
                FROM ride
                WHERE is_public = true
                  AND geom_geog IS NOT NULL
                  AND ST_DWithin(
                      geom_geog,
                      ST_SetSRID(ST_MakePoint(:lng, :lat), 4326)::geography,
                      :distance
                  )
                  AND simplified_ride_data IS NOT NULL
                LIMIT :limit
            """),
            {"lng": lng, "lat": lat, "distance": distance, "limit": limit},
        ).mappings().all()

        rides = []
        for row in rows:
            ride_data = row["simplified_ride_data"] or []
            downsampled = [
                [p["longitude"], p["latitude"], p.get("speed", 0)]
                for i, p in enumerate(ride_data)
                if i % 5 == 0 and p.get("longitude") is not None and p.get("latitude") is not None
            ]
            if downsampled:
                rides.append({"ride_id": row["id"], "coordinates": downsampled})
        return rides

    except Exception as e:
        logging.error(f"Error getting heatmap rides: {e}")
        return []


def get_public_rides_within_distance(session: Session, lng: float, lat: float, distance: float) -> List[Dict[str, Any]]:
    posts = feedQueries.fetch_posts_within_distance(session, lng, lat, distance)
    return _enrich_with_user_stats(session, posts)
