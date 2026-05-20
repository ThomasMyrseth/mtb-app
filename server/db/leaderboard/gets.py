from sqlalchemy.orm import Session
from sqlalchemy import text
from .schema import LeaderboardEntrySchema, LeaderboardViewForUserSchema


_POST_FIELDS = """
      (SELECT row_to_json(ride_obj) FROM (
        SELECT
          br.ride_id AS id,
          br.ride_created_at AS created_at,
          br.user_id,
          br.started_at,
          br.ended_at,
          br.title,
          br.description,
          br.distance,
          br.top_speed,
          br.likes,
          br.ride_location AS location,
          br.is_public,
          br.images
      ) ride_obj) AS ride,
      (
        SELECT COALESCE(json_agg(row_to_json(rd)), '[]'::json)
        FROM ride_data AS rd
        WHERE rd.ride_id = br.ride_id
      ) AS ride_data,
      (
        SELECT json_agg(row_to_json(t))
        FROM trails AS t
        WHERE t.id = :trail_id
      ) AS trails,
      (SELECT row_to_json(user_obj) FROM (
        SELECT
          u.id,
          u.created_at,
          u.firstname,
          u.lastname,
          u.email,
          u.nationality,
          u.profile_image_url,
          u.bio,
          u.location
      ) user_obj) AS user,
      (
        SELECT COALESCE(json_agg(row_to_json(c)), '[]'::json)
        FROM comments AS c
        WHERE c.ride_id = br.ride_id
      ) AS comments,
      (
        SELECT COUNT(*)::int
        FROM likes AS l
        WHERE l.ride_id = br.ride_id
      ) AS total_likes
"""

_CTE_RANKED_RIDES = """
  ranked_rides AS (
    SELECT
      r.id AS ride_id,
      r.user_id,
      r.created_at AS ride_created_at,
      r.started_at,
      r.ended_at,
      r.title,
      r.description,
      r.distance,
      r.top_speed,
      r.likes,
      r.location AS ride_location,
      r.is_public,
      r.images,
      rat.trail_id,
      EXTRACT(EPOCH FROM (r.ended_at - r.started_at)) AS duration_seconds,
      ROW_NUMBER() OVER (
        PARTITION BY r.user_id
        ORDER BY EXTRACT(EPOCH FROM (r.ended_at - r.started_at)) ASC
      ) AS user_ride_rank,
      ROW_NUMBER() OVER (
        ORDER BY EXTRACT(EPOCH FROM (r.ended_at - r.started_at)) ASC
      ) AS global_rank
    FROM ride AS r
    JOIN rides_at_trails AS rat ON r.id = rat.ride_id
    WHERE rat.trail_id = :trail_id
      AND r.started_at IS NOT NULL
      AND r.ended_at IS NOT NULL
      AND r.ended_at > r.started_at
  )
"""

_CTE_BEST_RIDES = """
  best_rides AS (
    SELECT *
    FROM ranked_rides
    WHERE user_ride_rank = 1
    ORDER BY duration_seconds ASC
  )
"""

_CTE_TOP_ENTRIES = f"""
  top_entries_data AS (
    SELECT
      br.global_rank,
      {_POST_FIELDS}
    FROM best_rides AS br
    JOIN users AS u ON br.user_id = u.id
    ORDER BY br.duration_seconds ASC
    LIMIT :max_limit
  )
"""

_CTE_USER_ENTRY = f"""
  user_entry_data AS (
    SELECT
      br.global_rank,
      {_POST_FIELDS}
    FROM best_rides AS br
    JOIN users AS u ON br.user_id = u.id
    WHERE br.user_id = CAST(:user_id AS UUID)
    LIMIT 1
  )
"""

_FINAL_SELECT = """
  SELECT json_build_object(
    'trail', (
      SELECT row_to_json(tw)
      FROM (
        SELECT
          t.*,
          ARRAY(
            SELECT DISTINCT url
            FROM trail_reviews tr
            CROSS JOIN LATERAL UNNEST(tr.media_urls) AS url
            WHERE tr.trail_id = t.id
              AND tr.media_urls IS NOT NULL
          ) AS image_urls
        FROM trails t
        WHERE t.id = :trail_id
      ) tw
    ),
    'my_entry', (
      SELECT row_to_json(post_obj) FROM (
        SELECT ride, ride_data, trails, total_likes, user, comments
        FROM user_entry_data
      ) post_obj
    ),
    'my_position', (SELECT global_rank FROM user_entry_data),
    'top_entries', COALESCE(
      (SELECT json_agg(post_json ORDER BY global_rank ASC)
       FROM (
         SELECT
           global_rank,
           row_to_json((SELECT d FROM (SELECT ride, ride_data, trails, total_likes, "user", comments) d)) AS post_json
         FROM top_entries_data
       ) ordered_posts),
      '[]'::json
    )
  )
"""

_GET_TRAIL_LEADERBOARD_SQL = text(
    "WITH"
    + _CTE_RANKED_RIDES + ","
    + _CTE_BEST_RIDES + ","
    + _CTE_TOP_ENTRIES + ","
    + _CTE_USER_ENTRY
    + _FINAL_SELECT
)

_EMPTY_LEADERBOARD = {
    'trail': None,
    'my_entry': None,
    'my_position': None,
    'top_entries': []
}


def getLeaderboardEntries(session: Session, trailId: str, limit: int, user_id: str) -> list[LeaderboardEntrySchema]:
    result = session.execute(
        _GET_TRAIL_LEADERBOARD_SQL,
        {'trail_id': trailId, 'max_limit': limit, 'user_id': user_id}
    ).scalar()
    return [LeaderboardEntrySchema.model_validate(entry) for entry in result] if result is not None else _EMPTY_LEADERBOARD


_POST_FIELDS_VIEW = """
      (SELECT row_to_json(ride_obj) FROM (
        SELECT
          br.ride_id AS id,
          br.ride_created_at AS created_at,
          br.user_id,
          br.started_at,
          br.ended_at,
          br.title,
          br.description,
          br.distance,
          br.top_speed,
          br.likes,
          br.ride_location AS location,
          br.is_public,
          br.images
      ) ride_obj) AS ride,
      (
        SELECT COALESCE(json_agg(row_to_json(rd)), '[]'::json)
        FROM ride_data AS rd
        WHERE rd.ride_id = br.ride_id
      ) AS ride_data,
      (
        SELECT json_agg(row_to_json(t))
        FROM trails AS t
        WHERE t.id = :trail_id
      ) AS trails,
      row_to_json(u.*) AS "user",
      (
        SELECT COALESCE(json_agg(row_to_json(c)), '[]'::json)
        FROM comments AS c
        WHERE c.ride_id = br.ride_id
      ) AS comments,
      (
        SELECT COUNT(*)::int
        FROM likes AS l
        WHERE l.ride_id = br.ride_id
      ) AS total_likes
"""

_CTE_RANKED_RIDES_VIEW = """
  ranked_rides AS (
    SELECT
      r.id AS ride_id,
      r.user_id,
      r.created_at AS ride_created_at,
      r.started_at,
      r.ended_at,
      r.title,
      r.description,
      r.distance,
      r.top_speed,
      r.likes,
      r.location AS ride_location,
      r.is_public,
      r.images,
      rat.trail_id,
      EXTRACT(EPOCH FROM (r.ended_at - r.started_at)) AS duration_seconds,
      (EXTRACT(EPOCH FROM (r.ended_at - r.started_at)) * 1000)::int AS duration_ms,
      ROW_NUMBER() OVER (
        PARTITION BY r.user_id
        ORDER BY EXTRACT(EPOCH FROM (r.ended_at - r.started_at)) ASC
      ) AS user_ride_rank,
      ROW_NUMBER() OVER (
        ORDER BY EXTRACT(EPOCH FROM (r.ended_at - r.started_at)) ASC
      ) AS global_rank
    FROM ride AS r
    JOIN rides_at_trails AS rat ON r.id = rat.ride_id
    WHERE rat.trail_id = :trail_id
      AND r.started_at IS NOT NULL
      AND r.ended_at IS NOT NULL
      AND r.ended_at > r.started_at
  )
"""

_CTE_BEST_RIDES_VIEW = """
  best_rides AS (
    SELECT *
    FROM ranked_rides
    WHERE user_ride_rank = 1
    ORDER BY duration_seconds ASC
  )
"""

_CTE_TOP_RIDES_VIEW = f"""
  top_rides_data AS (
    SELECT
      br.global_rank,
      br.duration_ms,
      br.ride_id,
      {_POST_FIELDS_VIEW}
    FROM best_rides AS br
    JOIN users AS u ON br.user_id = u.id
    ORDER BY br.duration_seconds ASC
    LIMIT :max_limit
  )
"""

_CTE_USER_RIDE_VIEW = f"""
  user_ride_data AS (
    SELECT
      br.global_rank,
      br.duration_ms,
      {_POST_FIELDS_VIEW}
    FROM best_rides AS br
    JOIN users AS u ON br.user_id = u.id
    WHERE br.user_id = CAST(:user_id AS UUID)
    LIMIT 1
  )
"""

_FINAL_SELECT_VIEW = """
  SELECT json_build_object(
    'trail', (
      SELECT row_to_json(tw)
      FROM (
        SELECT
          t.*,
          ARRAY(
            SELECT DISTINCT url
            FROM trail_reviews tr
            CROSS JOIN LATERAL UNNEST(tr.media_urls) AS url
            WHERE tr.trail_id = t.id
              AND tr.media_urls IS NOT NULL
          ) AS image_urls
        FROM trails t
        WHERE t.id = :trail_id
      ) tw
    ),
    'rides', COALESCE(
      (SELECT json_agg(post_json ORDER BY global_rank ASC)
       FROM (
         SELECT
           global_rank,
           row_to_json((SELECT d FROM (SELECT ride, ride_data, trails, total_likes, "user", comments) d)) AS post_json
         FROM top_rides_data
       ) ordered_posts),
      '[]'::json
    ),
    'my_ride', (
      SELECT row_to_json(post_obj) FROM (
        SELECT ride, ride_data, trails, total_likes, "user", comments
        FROM user_ride_data
      ) post_obj
    ),
    'my_position', (SELECT global_rank FROM user_ride_data),
    'best_time_ms', (SELECT duration_ms FROM top_rides_data ORDER BY global_rank ASC LIMIT 1),
    'best_time_ride_id', (SELECT ride_id::text FROM top_rides_data ORDER BY global_rank ASC LIMIT 1),
    'my_time_ms', (SELECT duration_ms FROM user_ride_data)
  )
"""

_GET_LEADERBOARD_VIEW_FOR_USER_SQL = text(
    "WITH"
    + _CTE_RANKED_RIDES_VIEW + ","
    + _CTE_BEST_RIDES_VIEW + ","
    + _CTE_TOP_RIDES_VIEW + ","
    + _CTE_USER_RIDE_VIEW
    + _FINAL_SELECT_VIEW
)

_EMPTY_LEADERBOARD_VIEW = {
    'trail': None,
    'rides': [],
    'my_ride': None,
    'my_position': None,
    'best_time_ms': None,
    'best_time_ride_id': None,
    'my_time_ms': None
}


def getLeaderboardViewForUser(session: Session, userId: str, limit: int, trail_id: str) -> LeaderboardViewForUserSchema:
    result = session.execute(
        _GET_LEADERBOARD_VIEW_FOR_USER_SQL,
        {'trail_id': trail_id, 'max_limit': limit, 'user_id': userId}
    ).scalar()
    return LeaderboardViewForUserSchema.model_validate(result) if result is not None else LeaderboardViewForUserSchema(**_EMPTY_LEADERBOARD_VIEW)
