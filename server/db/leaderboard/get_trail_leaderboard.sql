-- Function: get_trail_leaderboard
-- Returns leaderboard data in the format expected by Leaderboard.swift
--
-- Parameters:
--   trail_id: UUID of the trail
--   max_limit: Maximum number of top entries to return
--   user_id: ID of the requesting user
--
-- Returns: JSON object with structure:
-- {
--   "trail": {...},
--   "my_entry": {...Post object...},
--   "my_position": int,
--   "top_entries": [{...Post objects...}]
-- }

DROP FUNCTION get_trail_leaderboard;

CREATE OR REPLACE FUNCTION get_trail_leaderboard(
  trail_id uuid,
  max_limit int,
  user_id text
)
RETURNS json
LANGUAGE sql
AS $$
  WITH ranked_rides AS (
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
    WHERE rat.trail_id = get_trail_leaderboard.trail_id
      AND r.started_at IS NOT NULL
      AND r.ended_at IS NOT NULL
      AND r.ended_at > r.started_at
  ),
  best_rides AS (
    SELECT *
    FROM ranked_rides
    WHERE user_ride_rank = 1
    ORDER BY duration_seconds ASC
  ),
  top_entries_data AS (
    SELECT
      br.global_rank,
      -- Build ride object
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
      -- Build ride_data array
      (
        SELECT COALESCE(json_agg(row_to_json(rd)), '[]'::json)
        FROM ride_data AS rd
        WHERE rd.ride_id = br.ride_id
      ) AS ride_data,
      -- Build trails array (single trail)
      (
        SELECT json_agg(row_to_json(t))
        FROM trails AS t
        WHERE t.id = get_trail_leaderboard.trail_id
      ) AS trails,
      -- Build user object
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
      -- Build comments array
      (
        SELECT COALESCE(json_agg(row_to_json(c)), '[]'::json)
        FROM comments AS c
        WHERE c.ride_id = br.ride_id
      ) AS comments,
      -- Count total likes
      (
        SELECT COUNT(*)::int
        FROM likes AS l
        WHERE l.ride_id = br.ride_id
      ) AS total_likes
    FROM best_rides AS br
    JOIN users AS u ON br.user_id = u.id
    ORDER BY br.duration_seconds ASC
    LIMIT get_trail_leaderboard.max_limit
  ),
  user_entry_data AS (
    SELECT
      br.global_rank,
      -- Build ride object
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
      -- Build ride_data array
      (
        SELECT COALESCE(json_agg(row_to_json(rd)), '[]'::json)
        FROM ride_data AS rd
        WHERE rd.ride_id = br.ride_id
      ) AS ride_data,
      -- Build trails array (single trail)
      (
        SELECT json_agg(row_to_json(t))
        FROM trails AS t
        WHERE t.id = get_trail_leaderboard.trail_id
      ) AS trails,
      -- Build user object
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
      -- Build comments array
      (
        SELECT COALESCE(json_agg(row_to_json(c)), '[]'::json)
        FROM comments AS c
        WHERE c.ride_id = br.ride_id
      ) AS comments,
      -- Count total likes
      (
        SELECT COUNT(*)::int
        FROM likes AS l
        WHERE l.ride_id = br.ride_id
      ) AS total_likes
    FROM best_rides AS br
    JOIN users AS u ON br.user_id = u.id
    WHERE br.user_id = get_trail_leaderboard.user_id
    LIMIT 1
  )
  SELECT json_build_object(
    'trail', (
      SELECT row_to_json(t)
      FROM trails AS t
      WHERE t.id = get_trail_leaderboard.trail_id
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
           row_to_json((SELECT d FROM (SELECT ride, ride_data, trails, total_likes, user, comments) d)) AS post_json
         FROM top_entries_data
       ) ordered_posts),
      '[]'::json
    )
  );
$$;
