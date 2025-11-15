  -- Function: get_leaderboard_view_for_user
  -- Returns leaderboard data for a specific user on a specific trail
  -- in the format expected by LeaderboardTrailInfo.swift
  --
  -- Parameters:
  --   p_user_id: ID of the user
  --   p_trail_id: UUID of the trail
  --   max_limit: Maximum number of top rides to return
  --
  -- Returns: JSON object with structure:
  -- {
  --   "trail": {...Trail object...},
  --   "rides": [{...Post objects...}],
  --   "my_ride": {...Post object...},
  --   "my_position": int,
  --   "best_time_ms": int,
  --   "best_time_ride_id": string,
  --   "my_time_ms": int
  -- }

  CREATE OR REPLACE FUNCTION get_leaderboard_view_for_user(
    p_user_id text,
    p_trail_id uuid,
    max_limit int DEFAULT 100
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
      WHERE rat.trail_id = p_trail_id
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
    top_rides_data AS (
      SELECT
        br.global_rank,
        br.duration_ms,
        br.ride_id,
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
          WHERE t.id = p_trail_id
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
          FROM users u
          WHERE u.id = br.user_id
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
      LIMIT max_limit
    ),
    user_ride_data AS (
      SELECT
        br.global_rank,
        br.duration_ms,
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
          WHERE t.id = p_trail_id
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
          FROM users u
          WHERE u.id = br.user_id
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
      WHERE br.user_id = p_user_id
      LIMIT 1
    )
    SELECT json_build_object(
      'trail', (
        SELECT row_to_json(t)
        FROM trails AS t
        WHERE t.id = p_trail_id
      ),
      'rides', COALESCE(
        (SELECT json_agg(post_json ORDER BY global_rank ASC)
        FROM (
          SELECT
            global_rank,
            row_to_json((SELECT d FROM (SELECT ride, ride_data, trails, total_likes, user, comments) d)) AS post_json
          FROM top_rides_data
        ) ordered_posts),
        '[]'::json
      ),
      'my_ride', (
        SELECT row_to_json(post_obj) FROM (
          SELECT ride, ride_data, trails, total_likes, user, comments
          FROM user_ride_data
        ) post_obj
      ),
      'my_position', (SELECT global_rank FROM user_ride_data),
      'best_time_ms', (SELECT duration_ms FROM top_rides_data ORDER BY global_rank ASC LIMIT 1),
      'best_time_ride_id', (SELECT ride_id::text FROM top_rides_data ORDER BY global_rank ASC LIMIT 1),
      'my_time_ms', (SELECT duration_ms FROM user_ride_data)
    );
  $$;
