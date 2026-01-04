CREATE OR REPLACE FUNCTION get_friends_feed(
  input_user_id text,
  number_of_posts integer DEFAULT 100,
  post_offset integer DEFAULT 0
)
RETURNS json
LANGUAGE sql
STABLE
AS $$
  SELECT json_agg(post ORDER BY post->'ride'->>'created_at' DESC)
  FROM (
    SELECT json_build_object(
      'ride', to_json(r.*),
      'user', to_json(u.*),
      'ride_data', COALESCE(rd.ride_data_array, '[]'::json),
      'trails', COALESCE(rt.trails_array, '[]'::json),
      'comments', COALESCE(c.comments_array, '[]'::json),
      'total_likes', (SELECT COUNT(*) FROM likes AS l WHERE l.ride_id = r.id)
    ) AS post
    FROM ride AS r
    JOIN users AS u ON r.user_id = u.id

    -- KEY OPTIMIZATION: Join with follows table to filter at DB level
    JOIN follows AS f ON r.user_id = f.user_being_followed
                     AND f.follows_user = input_user_id

    -- 🧭 Ride data
    LEFT JOIN (
      SELECT
        ride_id,
        json_agg(
          json_build_object(
            'id', id,
            'created_at', created_at,
            'ride_id', ride_id,
            'timestamp', timestamp,
            'latitude', latitude,
            'longitude', longitude,
            'altitude', altitude,
            'altitude_accuracy', altitude_accuracy,
            'heading', heading,
            'speed', speed,
            'true_heading', true_heading,
            'heading_accuracy', heading_accuracy,
            'acceleration_x', acceleration_x,
            'acceleration_y', acceleration_y,
            'acceleration_z', acceleration_z,
            'horizontal_accuracy', horizontal_accuracy,
            'vertical_accuracy', vertical_accuracy,
            'accuracy', accuracy
          ) ORDER BY timestamp ASC
        ) AS ride_data_array
      FROM ride_data
      GROUP BY ride_id
    ) AS rd ON r.id = rd.ride_id

    -- 🗺️ Trails data
    LEFT JOIN (
      SELECT
        rat.ride_id,
        json_agg(
          json_build_object(
            'id', t.id,
            'name', t.name,
            'description', t.description,
            'difficulty', t.difficulty,
            'style', t.style,
            'coordinates', t.coordinates
          )
        ) AS trails_array
      FROM rides_at_trails AS rat
      JOIN trails t ON rat.trail_id = t.id
      GROUP BY rat.ride_id
    ) AS rt ON r.id = rt.ride_id

    -- 💬 Comments (with user info)
    LEFT JOIN (
      SELECT
        c.ride_id,
        json_agg(
          json_build_object(
            'id', c.id,
            'created_at', c.created_at,
            'ride_id', c.ride_id,
            'user_id', c.user_id,
            'comment', c.comment,
            'user_name', c.user_name
          ) ORDER BY c.created_at ASC
        ) AS comments_array
      FROM comments AS c
      JOIN users u ON c.user_id = u.id
      GROUP BY c.ride_id
    ) AS c ON r.id = c.ride_id

    WHERE r.is_public = true
    ORDER BY r.created_at DESC
    LIMIT number_of_posts
    OFFSET post_offset
  ) sub;
$$;
