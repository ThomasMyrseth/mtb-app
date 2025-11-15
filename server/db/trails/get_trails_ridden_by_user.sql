-- Function: get_trails_ridden_by_user
-- Returns trails that a specific user has ridden
--
-- Parameters:
--   user_id: text - ID of the user
--
-- Returns: JSON array of trail objects with structure:
-- [
--   {"id": "uuid", "name": "Trail Name"},
--   ...
-- ]

CREATE OR REPLACE FUNCTION get_trails_ridden_by_user(
  user_id text,
  number_of_trails_limit integer DEFAULT 100
)
RETURNS json
LANGUAGE sql
AS $$
  SELECT COALESCE(
    json_agg(
      json_build_object(
        'id', trail_id,
        'name', trail_name
      )
    ),
    '[]'::json
  )
  FROM (
    SELECT DISTINCT
      t.id::text as trail_id,
      t.name as trail_name
    FROM rides_at_trails rat
    JOIN ride r ON rat.ride_id = r.id
    JOIN trails t ON rat.trail_id = t.id
    WHERE r.user_id = get_trails_ridden_by_user.user_id
    ORDER BY t.name
    LIMIT number_of_trails_limit
  ) unique_trails;
$$;
