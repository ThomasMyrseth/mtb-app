import logging
import psycopg2.extras
from typing import Any, Dict, List, Optional
from db.pgClient import get_pg_connection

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


def _run_posts_query(where_clause: str, params: tuple, limit: int = 20, offset: int = 0) -> List[Dict[str, Any]]:
    sql = f"""
      SELECT json_agg(post ORDER BY post->'ride'->>'created_at' DESC)
      FROM (
        SELECT json_build_object(
          'ride',        to_json(r.*),
          'user',        to_json(u.*),
          'ride_data',   COALESCE(r.simplified_ride_data::json, '[]'::json),
          'trails',      COALESCE(rt.trails_array, '[]'::json),
          'comments',    COALESCE(c.comments_array, '[]'::json),
          'total_likes', (SELECT COUNT(*) FROM likes l WHERE l.ride_id = r.id)
        ) AS post
        FROM ride r
        JOIN users u ON r.user_id = u.id
        {_TRAILS_JOIN}
        {_COMMENTS_JOIN}
        WHERE {where_clause}
        ORDER BY r.created_at DESC
        LIMIT %s OFFSET %s
      ) sub
    """
    with get_pg_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(sql, params + (limit, offset))
            result = cur.fetchone()[0]
    posts = result or []
    # to_json(r.*) uses column name "images"; Swift expects "imageUrls"
    for post in posts:
        if post.get("ride"):
            post["ride"]["imageUrls"] = post["ride"].get("images") or []
    return posts


def fetch_my_posts(user_id: str, limit: int = 20, offset: int = 0) -> List[Dict[str, Any]]:
    try:
        return _run_posts_query("r.user_id = %s::uuid", (user_id,), limit, offset)
    except Exception as e:
        logging.error(f"[feedQueries] fetch_my_posts error: {e}")
        return []


def fetch_public_user_posts(user_id: str, limit: int = 20, offset: int = 0) -> List[Dict[str, Any]]:
    try:
        return _run_posts_query(
            "r.user_id = %s::uuid AND r.is_public = true", (user_id,), limit, offset
        )
    except Exception as e:
        logging.error(f"[feedQueries] fetch_public_user_posts error: {e}")
        return []


def fetch_latest_posts(limit: int = 100, offset: int = 0) -> List[Dict[str, Any]]:
    try:
        return _run_posts_query("r.is_public = true", (), limit, offset)
    except Exception as e:
        logging.error(f"[feedQueries] fetch_latest_posts error: {e}")
        return []


def fetch_friends_posts(user_id: str, limit: int = 100, offset: int = 0) -> List[Dict[str, Any]]:
    try:
        return _run_posts_query(
            "r.is_public = true AND EXISTS "
            "(SELECT 1 FROM follows f WHERE f.user_being_followed = r.user_id AND f.follows_user = %s::uuid)",
            (user_id,), limit, offset
        )
    except Exception as e:
        logging.error(f"[feedQueries] fetch_friends_posts error: {e}")
        return []


def fetch_my_latest_post(user_id: str) -> Optional[Dict[str, Any]]:
    try:
        posts = _run_posts_query(
            "r.user_id = %s::uuid AND r.is_public = true", (user_id,), limit=1
        )
        return posts[0] if posts else None
    except Exception as e:
        logging.error(f"[feedQueries] fetch_my_latest_post error: {e}")
        return None
