import logging
from typing import Any, Dict, List, Optional
from sqlalchemy import text
from sqlalchemy.orm import Session


_TRAILS_JOIN = """
    LEFT JOIN (
      SELECT rat.ride_id, json_agg(json_build_object(
        'id', t.id,
        'name', t.name,
        'description', t.description,
        'style', t.style,
        'coordinates', t.coordinates,
        'difficulty', t.average_difficulty
      )) AS trails_array
      FROM rides_at_trails rat
      JOIN trails t ON rat.trail_id = t.id
      GROUP BY rat.ride_id
    ) AS rt ON r.id = rt.ride_id
"""

_COMMENTS_JOIN = """
    LEFT JOIN (
      SELECT c.ride_id, json_agg(json_build_object(
        'id', c.id,
        'created_at', c.created_at,
        'ride_id', c.ride_id,
        'user_id', c.user_id,
        'comment', c.comment,
        'user_name', c.user_name
      ) ORDER BY c.created_at ASC) AS comments_array
      FROM comments c
      JOIN users u ON c.user_id = u.id
      GROUP BY c.ride_id
    ) AS c ON r.id = c.ride_id
"""

_SEGMENTS_JOIN = """
    LEFT JOIN (
        SELECT sr.ride_id,
        json_agg(json_build_object(
            'id', s.id,
            'name', s.name,
            'created_at', s.created_at,
            'coordinates', s.coordinates,
            'created_by', s.created_by,
            'ride_count', s.ride_count,
            'ridden_by', s.ridden_by,
            'trail_id', s.trail_id,
            'rides', (
                SELECT COALESCE(json_agg(json_build_object(
                    'id', sr2.id,
                    'segment_id', sr2.segment_id,
                    'created_at', sr2.created_at,
                    'user_id', sr2.user_id,
                    'ride_id', sr2.ride_id,
                    'start_time', sr2.start_time,
                    'end_time', sr2.end_time
                )), '[]'::json)
                FROM segment_ride sr2
                WHERE sr2.segment_id = s.id
            )
        )) AS segments_array
        FROM segment_ride sr
        JOIN segments s ON sr.segment_id = s.id
        GROUP BY sr.ride_id
    ) AS seg ON r.id = seg.ride_id
"""


def _run_posts_query(session: Session, where_clause: str, params: dict, limit: int = 20, offset: int = 0) -> List[Dict[str, Any]]:
    sql = text(f"""
      SELECT json_agg(post ORDER BY post->'ride'->>'created_at' DESC)
      FROM (
        SELECT json_build_object(
          'ride',        to_json(r.*),
          'user',        to_json(u.*),
          'ride_data',   COALESCE(r.simplified_ride_data::json, '[]'::json),
          'trails',      COALESCE(rt.trails_array, '[]'::json),
          'comments',    COALESCE(c.comments_array, '[]'::json),
          'likes', (SELECT COALESCE(json_agg(to_json(l.*)), '[]'::json) FROM likes l WHERE l.ride_id = r.id),
          'segments',    COALESCE(seg.segments_array, '[]'::json)
        ) AS post
        FROM ride r
        JOIN users u ON r.user_id = u.id
        {_TRAILS_JOIN}
        {_COMMENTS_JOIN}
        {_SEGMENTS_JOIN}
        WHERE {where_clause}
        ORDER BY r.created_at DESC
        LIMIT :limit OFFSET :offset
      ) sub
    """)
    result = session.execute(sql, {**params, "limit": limit, "offset": offset}).scalar()
    posts = result or []
    for post in posts:
        if post.get("ride"):
            post["ride"]["imageUrls"] = post["ride"].get("images") or []
    return posts


def fetch_my_posts(session: Session, user_id: str, limit: int = 20, offset: int = 0) -> List[Dict[str, Any]]:
    try:
        return _run_posts_query(session, "r.user_id = cast(:user_id as uuid)", {"user_id": user_id}, limit, offset)
    except Exception as e:
        logging.error(f"[feedQueries] fetch_my_posts error: {e}")
        return []


def fetch_public_user_posts(session: Session, user_id: str, limit: int = 20, offset: int = 0) -> List[Dict[str, Any]]:
    try:
        return _run_posts_query(
            session,
            "r.user_id = CAST(:user_id AS UUID) AND r.is_public = true",
            {"user_id": user_id},
            limit, offset
        )
    except Exception as e:
        logging.error(f"[feedQueries] fetch_public_user_posts error: {e}")
        return []


def fetch_latest_posts(session: Session, limit: int = 100, offset: int = 0) -> List[Dict[str, Any]]:
    try:
        return _run_posts_query(session, "r.is_public = true", {}, limit, offset)
    except Exception as e:
        logging.error(f"[feedQueries] fetch_latest_posts error: {e}")
        return []


def fetch_friends_posts(session: Session, user_id: str, limit: int = 100, offset: int = 0) -> List[Dict[str, Any]]:
    try:
        return _run_posts_query(
            session,
            "r.is_public = true AND EXISTS "
            "(SELECT 1 FROM follows f WHERE f.user_being_followed = r.user_id AND f.follows_user = CAST(:user_id AS UUID))",
            {"user_id": user_id},
            limit, offset
        )
    except Exception as e:
        logging.error(f"[feedQueries] fetch_friends_posts error: {e}")
        return []


def fetch_posts_within_distance(session: Session, lng: float, lat: float, distance: float, limit: int = 100) -> List[Dict[str, Any]]:
    try:
        return _run_posts_query(
            session,
            "r.is_public = true AND r.geom_geog IS NOT NULL "
            "AND ST_DWithin(r.geom_geog, ST_SetSRID(ST_MakePoint(:lng, :lat), 4326)::geography, :distance)",
            {"lng": lng, "lat": lat, "distance": distance},
            limit,
        )
    except Exception as e:
        logging.error(f"[feedQueries] fetch_posts_within_distance error: {e}")
        return []


def fetch_my_latest_post(session: Session, user_id: str) -> Optional[Dict[str, Any]]:
    try:
        posts = _run_posts_query(
            session,
            "r.user_id = CAST(:user_id AS UUID) AND r.is_public = true",
            {"user_id": user_id},
            limit=1
        )
        return posts[0] if posts else None
    except Exception as e:
        logging.error(f"[feedQueries] fetch_my_latest_post error: {e}")
        return None
