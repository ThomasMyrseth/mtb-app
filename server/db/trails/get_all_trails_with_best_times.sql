-- Function: get_all_trails_with_best_times
-- Returns all trails with their best time (world record)
--
-- Returns: JSON array of trail objects with structure:
-- [
--   {
--     "id": "uuid",
--     "name": "Trail Name",
--     "has_ridden": false,
--     "my_position": null,
--     "best_time_ms": 180000,
--     "my_time_ms": null
--   },
--   ...
-- ]

DROP FUNCTION get_all_trails_with_best_times;

CREATE OR REPLACE FUNCTION get_all_trails_with_best_times()
RETURNS jsonb
LANGUAGE sql
AS $$
  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'id', trail_id,
        'name', trail_name,
        'has_ridden', false,
        'my_position', NULL,
        'best_time_ms', best_time_ms,
        'my_time_ms', NULL
      )
    ),
    '[]'::jsonb
  )
  FROM (
    SELECT
      t.id::text as trail_id,
      t.name as trail_name,
      (
        SELECT (EXTRACT(EPOCH FROM MIN(r.ended_at - r.started_at)) * 1000)::integer
        FROM rides_at_trails rat
        JOIN ride r ON rat.ride_id = r.id
        WHERE rat.trail_id = t.id
          AND r.started_at IS NOT NULL
          AND r.ended_at IS NOT NULL
      ) as best_time_ms
    FROM trails t
    ORDER BY t.name
  ) trails_data;
$$;
