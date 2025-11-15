-- Function: get_trails_ridden_by_user
-- Returns trails that a specific user has ridden
--
-- Parameters:
--   user_id: text - ID of the user
--
-- Returns: JSON array of trail objects with structure:
-- [
--   {
--     "id": "uuid",
--     "name": "Trail Name",
--     "hasRidden": true,
--     "myPosition": 5,
--     "bestTimeMs": 180000,
--     "myTimeMs": 210000
--   },
--   ...
-- ]

DROP FUNCTION get_trails_ridden_by_user;

CREATE OR REPLACE FUNCTION get_trails_ridden_by_user(
  user_id text,
  number_of_trails_limit integer DEFAULT 100
)
RETURNS jsonb
LANGUAGE sql
AS $$
  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'id', trail_id,
        'name', trail_name,
        'has_ridden', true,
        'my_position', my_position,
        'best_time_ms', best_time_ms,
        'my_time_ms', my_time_ms
      )
    ),
    '[]'::jsonb
  )
  FROM (
    SELECT DISTINCT ON (t.id)
      t.id::text as trail_id,
      t.name as trail_name,
      (
        SELECT (EXTRACT(EPOCH FROM (r.ended_at - r.started_at)) * 1000)::integer
        FROM rides_at_trails rat2
        JOIN ride r ON rat2.ride_id = r.id
        WHERE rat2.trail_id = t.id
          AND r.user_id = get_trails_ridden_by_user.user_id
          AND r.started_at IS NOT NULL
          AND r.ended_at IS NOT NULL
        ORDER BY (r.ended_at - r.started_at) ASC
        LIMIT 1
      ) as my_time_ms,
      (
        SELECT (EXTRACT(EPOCH FROM (r.ended_at - r.started_at)) * 1000)::integer
        FROM rides_at_trails rat2
        JOIN ride r ON rat2.ride_id = r.id
        WHERE rat2.trail_id = t.id
          AND r.started_at IS NOT NULL
          AND r.ended_at IS NOT NULL
        ORDER BY (r.ended_at - r.started_at) ASC
        LIMIT 1
      ) as best_time_ms,
      (
        SELECT COUNT(*) + 1
        FROM (
          SELECT r.user_id, MIN(r.ended_at - r.started_at) as best_time
          FROM rides_at_trails rat2
          JOIN ride r ON rat2.ride_id = r.id
          WHERE rat2.trail_id = t.id
            AND r.started_at IS NOT NULL
            AND r.ended_at IS NOT NULL
          GROUP BY r.user_id
        ) leaderboard
        WHERE leaderboard.best_time < (
          SELECT MIN(r.ended_at - r.started_at)
          FROM rides_at_trails rat2
          JOIN ride r ON rat2.ride_id = r.id
          WHERE rat2.trail_id = t.id
            AND r.user_id = get_trails_ridden_by_user.user_id
            AND r.started_at IS NOT NULL
            AND r.ended_at IS NOT NULL
        )
      )::integer as my_position
    FROM rides_at_trails rat
    JOIN ride r ON rat.ride_id = r.id
    JOIN trails t ON rat.trail_id = t.id
    WHERE r.user_id = get_trails_ridden_by_user.user_id
    ORDER BY t.id, t.name
    LIMIT number_of_trails_limit
  ) unique_trails;
$$;

