

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


CREATE SCHEMA IF NOT EXISTS "public";


ALTER SCHEMA "public" OWNER TO "pg_database_owner";


COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE OR REPLACE FUNCTION "public"."add_like"("liked_by_user_id" "text", "liked_post_ride_id" "text") RETURNS "void"
    LANGUAGE "plpgsql"
    AS $$
BEGIN
    -- Increment the like counter
    UPDATE ride
    SET likes = likes + 1
    WHERE ride.id = liked_post_ride_id;

    -- Insert the new like
    INSERT INTO likes(id, ride_id, liked_by)
    VALUES (gen_random_uuid(), liked_post_ride_id, liked_by_user_id);

END;
$$;


ALTER FUNCTION "public"."add_like"("liked_by_user_id" "text", "liked_post_ride_id" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."build_ride_geometry"("p_ride_id" "text") RETURNS "void"
    LANGUAGE "plpgsql"
    AS $$                                                                        
  DECLARE                                                                                   
    point_count INTEGER;                                                                    
    ride_geom geometry;                                                                     
  BEGIN                                                                                     
    SELECT COUNT(*) INTO point_count FROM ride_data WHERE ride_id = p_ride_id;              
    IF point_count >= 2 THEN                                                                
      SELECT ST_SetSRID(                                                                    
        ST_MakeLine(ST_MakePoint(longitude, latitude) ORDER BY timestamp),                  
        4326                                                                                
      ) INTO ride_geom                                                                      
      FROM ride_data WHERE ride_id = p_ride_id;                                             
                                                                                            
      UPDATE ride SET                                                                       
        geom = ride_geom,                                                                   
        geom_z10 = ST_Simplify(ride_geom, 0.0005),                                          
        geom_z14 = ST_Simplify(ride_geom, 0.0001)                                           
      WHERE id = p_ride_id;                                                                 
    END IF;                                                                                 
  END;                                                                                      
  $$;


ALTER FUNCTION "public"."build_ride_geometry"("p_ride_id" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."coordinates_to_linestring"("coords_json" "jsonb") RETURNS "public"."geometry"
    LANGUAGE "plpgsql"
    AS $$
DECLARE
    point_record jsonb;
    geom_text text;
    points text[] := '{}';
BEGIN
    -- Only process if it is an array with 2+ points
    IF coords_json IS NULL OR jsonb_typeof(coords_json) != 'array' OR jsonb_array_length(coords_json) < 2 THEN
        RETURN NULL;
    END IF;

    FOR i IN 0..jsonb_array_length(coords_json)-1 LOOP
        point_record := coords_json->i;

        -- Skip if the point is not an array of 2 elements
        IF jsonb_typeof(point_record) != 'array' OR jsonb_array_length(point_record) < 2 THEN
            CONTINUE;
        END IF;

        points := points || ((point_record->>0) || ' ' || (point_record->>1));
    END LOOP;

    -- Return NULL if not enough valid points
    IF array_length(points, 1) < 2 THEN
        RETURN NULL;
    END IF;

    geom_text := 'LINESTRING(' || array_to_string(points, ',') || ')';
    RETURN ST_GeomFromText(geom_text, 4326);
EXCEPTION
    WHEN OTHERS THEN
        RETURN NULL;
END;
$$;


ALTER FUNCTION "public"."coordinates_to_linestring"("coords_json" "jsonb") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_all_trails_with_best_times"() RETURNS "jsonb"
    LANGUAGE "sql"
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


ALTER FUNCTION "public"."get_all_trails_with_best_times"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_friends_feed"("input_user_id" "text", "number_of_posts" integer DEFAULT 100, "post_offset" integer DEFAULT 0) RETURNS json
    LANGUAGE "sql" STABLE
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


ALTER FUNCTION "public"."get_friends_feed"("input_user_id" "text", "number_of_posts" integer, "post_offset" integer) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_latest_posts"("number_of_posts" integer DEFAULT 100, "post_offset" integer DEFAULT 0) RETURNS json
    LANGUAGE "sql"
    AS $$SELECT json_agg(post ORDER BY post->'ride'->>'created_at' DESC)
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
) sub;$$;


ALTER FUNCTION "public"."get_latest_posts"("number_of_posts" integer, "post_offset" integer) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_leaderboard_view_for_user"("p_user_id" "text", "p_trail_id" "uuid", "max_limit" integer DEFAULT 100) RETURNS json
    LANGUAGE "sql"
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
      -- Build user object from joined data
      row_to_json(u.*) AS ride_user,  -- Changed column name from "user" to "ride_user"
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
      -- Build user object from joined data
      row_to_json(u.*) AS ride_user,  -- Changed column name from "user" to "ride_user"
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
          row_to_json((SELECT d FROM (SELECT ride, ride_data, trails, total_likes, ride_user AS user, comments) d)) AS post_json
        FROM top_rides_data
      ) ordered_posts),
      '[]'::json
    ),
    'my_ride', (
      SELECT row_to_json(post_obj) FROM (
        SELECT ride, ride_data, trails, total_likes, ride_user AS user, comments
        FROM user_ride_data
      ) post_obj
    ),
    'my_position', (SELECT global_rank FROM user_ride_data),
    'best_time_ms', (SELECT duration_ms FROM top_rides_data ORDER BY global_rank ASC LIMIT 1),
    'best_time_ride_id', (SELECT ride_id::text FROM top_rides_data ORDER BY global_rank ASC LIMIT 1),
    'my_time_ms', (SELECT duration_ms FROM user_ride_data)
  );
$$;


ALTER FUNCTION "public"."get_leaderboard_view_for_user"("p_user_id" "text", "p_trail_id" "uuid", "max_limit" integer) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_my_latest_post"("user_id" "uuid") RETURNS json
    LANGUAGE "sql"
    AS $$SELECT json_build_object(
    'imageUrls', '[]'::json,
    'ride', to_json(r.*),
    'user', to_json(u.*),
    'ride_data', COALESCE(rd.ride_data_array, '[]'::json),
    'comments', COALESCE(c.comments_array, '[]'::json),
    'total_likes', (SELECT COUNT(*) FROM likes AS l WHERE l.ride_id = r.id)
)
FROM ride AS r
JOIN users AS u ON r.user_id = u.id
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

LEFT JOIN (
    SELECT
        c.ride_id,
        json_agg(
            json_build_object(
                'id', c.id,
                'created_at', c.created_at,
                'ride_id', c.ride_id,
                'comment', c.comment,
                'user_id', c.user_id,
                'user_name', c.user_name
            ) ORDER BY c.created_at ASC
        ) AS comments_array
    FROM comments c
    JOIN users u ON c.user_id = u.id
    GROUP BY c.ride_id
) AS c ON r.id = c.ride_id

WHERE r.user_id = user_id
  AND r.is_public = true
ORDER BY r.created_at DESC
LIMIT 1;$$;


ALTER FUNCTION "public"."get_my_latest_post"("user_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_my_posts"("user_id" "uuid") RETURNS json
    LANGUAGE "sql"
    AS $$
  SELECT json_agg(
    post_data ORDER BY created_at DESC
  )
  FROM (
    SELECT 
      json_build_object(
        'imageUrls', '[]'::json,
        'ride', to_json(r.*),
        'user', to_json(u.*),
        'ride_data', COALESCE(rd.ride_data_array, '[]'::json),
        'total_likes', (SELECT COUNT(*) FROM likes AS l WHERE l.ride_id = r.id)
      ) AS post_data,
      r.created_at
    FROM ride AS r
    JOIN users AS u ON r.user_id = u.id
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
            'altitude', altitude
          ) ORDER BY timestamp ASC
        ) AS ride_data_array
      FROM ride_data
      GROUP BY ride_id
    ) AS rd ON r.id = rd.ride_id
    WHERE r.user_id = user_id
      AND r.is_public = true
    ORDER BY r.created_at DESC
  ) AS posts;
$$;


ALTER FUNCTION "public"."get_my_posts"("user_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_my_posts"("input_user_id" "text", "number_of_posts" integer DEFAULT 10, "post_offset" integer DEFAULT 0) RETURNS json
    LANGUAGE "sql"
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

    WHERE r.user_id = input_user_id
      AND r.is_public = true
    ORDER BY r.created_at DESC
    LIMIT number_of_posts
    OFFSET post_offset
  ) sub;
$$;


ALTER FUNCTION "public"."get_my_posts"("input_user_id" "text", "number_of_posts" integer, "post_offset" integer) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_rides_in_tile"("tile_z" integer, "tile_x" integer, "tile_y" integer) RETURNS TABLE("id" "text", "user_id" "text", "title" "text", "distance" smallint, "started_at" timestamp with time zone, "geom_wkt" "text")
    LANGUAGE "plpgsql"
    AS $$                                                                                   
  DECLARE                                                                                   
    bbox geometry;                                                                          
    n FLOAT := (1 << tile_z);                                                               
    lon_min FLOAT := tile_x / n * 360.0 - 180.0;                                            
    lon_max FLOAT := (tile_x + 1) / n * 360.0 - 180.0;                                      
    lat_max FLOAT := DEGREES(ATAN(SINH(PI() * (1 - 2.0 * tile_y / n))));                    
    lat_min FLOAT := DEGREES(ATAN(SINH(PI() * (1 - 2.0 * (tile_y + 1) / n))));              
  BEGIN                                                                                     
    bbox := ST_MakeEnvelope(lon_min, lat_min, lon_max, lat_max, 4326);                      
    RETURN QUERY                                                                            
    SELECT r.id, r.user_id, r.title, r.distance, r.started_at,                              
      CASE WHEN tile_z <= 11 THEN ST_AsText(r.geom_z10) ELSE ST_AsText(r.geom_z14) END as   
  geom_wkt                                                                                  
    FROM ride r                                                                             
    WHERE r.is_public = true AND r.geom IS NOT NULL                                         
      AND CASE WHEN tile_z <= 11 THEN ST_Intersects(r.geom_z10, bbox) ELSE                  
  ST_Intersects(r.geom_z14, bbox) END;                                                      
  END;                                                                                      
  $$;


ALTER FUNCTION "public"."get_rides_in_tile"("tile_z" integer, "tile_x" integer, "tile_y" integer) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_rides_within_distance"("start_lat" double precision, "start_lng" double precision, "distance_meters" double precision) RETURNS TABLE("id" "text", "user_id" "text", "title" "text", "description" "text", "location" "text", "distance" smallint, "top_speed" smallint, "likes" smallint, "is_public" boolean, "started_at" timestamp with time zone, "ended_at" timestamp with time zone, "created_at" timestamp with time zone, "images" "text"[], "distance_from_point" double precision, "ride_data" "jsonb")
    LANGUAGE "plpgsql"
    AS $$BEGIN
    RETURN QUERY
    SELECT
        r.id,
        r.user_id,
        r.title,
        r.description,
        r.location,
        r.distance,
        r.top_speed,
        r.likes,
        r.is_public,
        r.started_at,
        r.ended_at,
        r.created_at,
        r.images,
        -- shortest distance between any recorded point in this ride and the target coordinate
        (
            SELECT MIN(
                ST_Distance(
                    ST_SetSRID(ST_MakePoint(start_lng, start_lat), 4326)::geography,
                    ST_SetSRID(ST_MakePoint(rd.longitude, rd.latitude), 4326)::geography
                )
            )
            FROM ride_data rd
            WHERE rd.ride_id = r.id
        ) AS distance_from_point,
        -- include only the ride_data points that fall within distance_meters
        (
            SELECT jsonb_agg(rd)
            FROM ride_data rd
            WHERE rd.ride_id = r.id
              AND ST_DWithin(
                    ST_SetSRID(ST_MakePoint(start_lng, start_lat), 4326)::geography,
                    ST_SetSRID(ST_MakePoint(rd.longitude, rd.latitude), 4326)::geography,
                    distance_meters
              )
        ) AS ride_data
    FROM ride r
    WHERE EXISTS (
        SELECT 1
        FROM ride_data rd
        WHERE rd.ride_id = r.id
          AND ST_DWithin(
                ST_SetSRID(ST_MakePoint(start_lng, start_lat), 4326)::geography,
                ST_SetSRID(ST_MakePoint(rd.longitude, rd.latitude), 4326)::geography,
                distance_meters
          )
    )
    ORDER BY distance_from_point ASC;
END;$$;


ALTER FUNCTION "public"."get_rides_within_distance"("start_lat" double precision, "start_lng" double precision, "distance_meters" double precision) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_trail_at_point"("p_lat" double precision, "p_lng" double precision, "p_tolerance_meters" double precision DEFAULT 50.0) RETURNS TABLE("id" "uuid", "name" "text", "description" "text", "difficulty" "text", "style" "text", "coordinates" "jsonb", "distance_meters" double precision)
    LANGUAGE "plpgsql"
    AS $$
DECLARE
  search_point geometry;
BEGIN
  search_point := ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326);

  RETURN QUERY
  SELECT
    t.id,
    t.name,
    t.description,
    t.difficulty,
    t.style,
    t.coordinates,
    ST_Distance(t.geom::geography, search_point::geography) as distance_meters
  FROM trails t
  WHERE
    t.geom IS NOT NULL
    AND ST_DWithin(t.geom::geography, search_point::geography, p_tolerance_meters)
  ORDER BY ST_Distance(t.geom::geography, search_point::geography)
  LIMIT 1;
END;
$$;


ALTER FUNCTION "public"."get_trail_at_point"("p_lat" double precision, "p_lng" double precision, "p_tolerance_meters" double precision) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_trail_leaderboard"("trail_id" "uuid", "max_limit" integer, "user_id" "text") RETURNS json
    LANGUAGE "sql"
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


ALTER FUNCTION "public"."get_trail_leaderboard"("trail_id" "uuid", "max_limit" integer, "user_id" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_trail_names_within_distance"("p_lng" double precision, "p_lat" double precision, "p_limit" integer DEFAULT 50) RETURNS "jsonb"
    LANGUAGE "sql" STABLE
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
      WHERE t.geom IS NOT NULL         
      AND t.name != ''    
      AND t.name != ' '
      AND LOWER(t.name) NOT LIKE '%unknown%'                                               
      ORDER BY t.geom <-> ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)                       
      LIMIT p_limit                                                                          
    ) trails_data;                                                                           
  $$;


ALTER FUNCTION "public"."get_trail_names_within_distance"("p_lng" double precision, "p_lat" double precision, "p_limit" integer) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_trails_in_bounds"("sw_lng" double precision, "sw_lat" double precision, "ne_lng" double precision, "ne_lat" double precision) RETURNS TABLE("id" "uuid", "name" "text", "description" "text", "difficulty" "text", "style" "text", "coordinates" "jsonb", "created_at" timestamp with time zone, "created_by" "text")
    LANGUAGE "plpgsql"
    AS $$
BEGIN
    RETURN QUERY
    SELECT 
        t.id,
        t.name,
        t.description,
        t.difficulty,
        t.style,
        t.coordinates,
        t.created_at,
        t.created_by
    FROM trails t
    WHERE t.geom IS NOT NULL
      AND ST_Intersects(
            t.geom,
            ST_MakeEnvelope(sw_lng, sw_lat, ne_lng, ne_lat, 4326)
      );
END;
$$;


ALTER FUNCTION "public"."get_trails_in_bounds"("sw_lng" double precision, "sw_lat" double precision, "ne_lng" double precision, "ne_lat" double precision) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_trails_in_tile"("tile_z" integer, "tile_x" integer, "tile_y" integer) RETURNS TABLE("id" "uuid", "name" "text", "difficulty" "text", "style" "text", "coordinates" "jsonb", "geom_wkt" "text")
    LANGUAGE "plpgsql"
    AS $$
DECLARE
  bbox geometry;
  n FLOAT := (1 << tile_z);
  lon_min FLOAT := tile_x / n * 360.0 - 180.0;
  lon_max FLOAT := (tile_x + 1) / n * 360.0 - 180.0;
  lat_max FLOAT := DEGREES(ATAN(SINH(PI() * (1 - 2.0 * tile_y / n))));
  lat_min FLOAT := DEGREES(ATAN(SINH(PI() * (1 - 2.0 * (tile_y + 1) / n))));
BEGIN
  -- Create bounding box for the tile
  bbox := ST_MakeEnvelope(lon_min, lat_min, lon_max, lat_max, 4326);

  RETURN QUERY
  SELECT
    t.id,
    t.name,
    t.difficulty,
    t.style,
    t.coordinates,
    -- Use appropriate simplified geometry based on zoom level
    CASE
      WHEN tile_z <= 11 THEN ST_AsText(t.geom_z10)
      ELSE ST_AsText(t.geom_z14)
    END as geom_wkt
  FROM trails t
  WHERE
    CASE
      WHEN tile_z <= 11 THEN ST_Intersects(t.geom_z10, bbox)
      ELSE ST_Intersects(t.geom_z14, bbox)
    END
    AND t.geom IS NOT NULL;
END;
$$;


ALTER FUNCTION "public"."get_trails_in_tile"("tile_z" integer, "tile_x" integer, "tile_y" integer) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_trails_ridden_by_user"("user_id" "text", "number_of_trails_limit" integer DEFAULT 100) RETURNS "jsonb"
    LANGUAGE "sql"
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


ALTER FUNCTION "public"."get_trails_ridden_by_user"("user_id" "text", "number_of_trails_limit" integer) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_trails_within_distance"("start_lng" double precision, "start_lat" double precision, "distance_meters" integer DEFAULT 10000) RETURNS TABLE("id" "uuid", "name" "text", "description" "text", "difficulty" "text", "style" "text", "coordinates" "jsonb", "created_at" timestamp with time zone, "created_by" "text", "distance_from_start" double precision)
    LANGUAGE "plpgsql"
    AS $$
BEGIN
    RETURN QUERY
    SELECT 
        t.id,
        t.name,
        t.description,
        t.difficulty,
        t.style,
        t.coordinates,
        t.created_at,
        t.created_by,
        ST_Distance(
            ST_SetSRID(ST_MakePoint(start_lng, start_lat), 4326)::geography,
            t.geom::geography
        ) as distance_from_start
    FROM trails t
    WHERE t.geom IS NOT NULL
      AND ST_DWithin(
            ST_SetSRID(ST_MakePoint(start_lng, start_lat), 4326)::geography,
            t.geom::geography,
            distance_meters
      )
    ORDER BY distance_from_start ASC;
END;
$$;


ALTER FUNCTION "public"."get_trails_within_distance"("start_lng" double precision, "start_lat" double precision, "distance_meters" integer) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."remove_like"("liked_by_user_id" "text", "liked_post_ride_id" "text") RETURNS "void"
    LANGUAGE "plpgsql"
    AS $$
BEGIN
    -- Insert the new like
    DELETE FROM likes
    WHERE likes.liked_by = liked_by_user_id
    AND likes.ride_id = liked_post_ride_id;

    -- Increment the like counter
    UPDATE ride
    SET likes = likes - 1
    WHERE ride.id = liked_post_ride_id;
END;
$$;


ALTER FUNCTION "public"."remove_like"("liked_by_user_id" "text", "liked_post_ride_id" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."search_users"("q" "text", "lim" integer DEFAULT 10) RETURNS TABLE("id" "text", "firstname" "text", "lastname" "text")
    LANGUAGE "sql" STABLE
    AS $$
  SELECT id, firstname, lastname
  FROM users
  WHERE fullname ILIKE '%' || q || '%'
  ORDER BY similarity(fullname, q) DESC
  LIMIT lim;
$$;


ALTER FUNCTION "public"."search_users"("q" "text", "lim" integer) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."sync_trail_geom_from_coordinates"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
DECLARE
  point_list text[];
  i integer;
  coord jsonb;
BEGIN
  -- Handle NULL or invalid coordinates by clearing geometry
  IF NEW.coordinates IS NULL OR jsonb_typeof(NEW.coordinates) != 'array' OR jsonb_array_length(NEW.coordinates) < 2 THEN
    NEW.geom := NULL;
    NEW.geom_z10 := NULL;
    NEW.geom_z14 := NULL;
    RETURN NEW;
  END IF;

  -- Build array of 'lng lat' strings
  FOR i IN 0..jsonb_array_length(NEW.coordinates)-1 LOOP
    coord := NEW.coordinates->i;
    -- Ensure coordinate is valid [lng, lat]
    IF jsonb_typeof(coord) = 'array' AND jsonb_array_length(coord) >= 2 THEN
        point_list := array_append(point_list,
            (coord->>0) || ' ' || (coord->>1)
        );
    END IF;
  END LOOP;

  -- Only create geometry if we have enough points
  IF array_length(point_list, 1) >= 2 THEN
    -- Create LINESTRING from points
    NEW.geom := ST_SetSRID(
      ST_GeomFromText('LINESTRING(' || array_to_string(point_list, ', ') || ')'),
      4326
    );

    -- Also set simplified versions directly
    -- z10: ~50m tolerance (zoom levels 8-11)
    NEW.geom_z10 := ST_Simplify(NEW.geom, 0.0005);
    -- z14: ~10m tolerance (zoom levels 12-18)
    NEW.geom_z14 := ST_Simplify(NEW.geom, 0.0001);
  ELSE
    NEW.geom := NULL;
    NEW.geom_z10 := NULL;
    NEW.geom_z14 := NULL;
  END IF;

  RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."sync_trail_geom_from_coordinates"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."trigger_build_ride_geometry"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
DECLARE
    point_count INTEGER;
    ride_geom geometry;
BEGIN
    -- Count points for this ride
    SELECT COUNT(*) INTO point_count FROM ride_data WHERE ride_id = NEW.ride_id;
    
    -- Only build geometry if we have at least 2 points
    IF point_count >= 2 THEN
        -- Build LineString from all ride_data points ordered by timestamp
        SELECT ST_SetSRID(
            ST_MakeLine(ST_MakePoint(longitude, latitude) ORDER BY timestamp),
            4326
        ) INTO ride_geom
        FROM ride_data WHERE ride_id = NEW.ride_id;
        
        -- Update ride with full and simplified geometries
        UPDATE ride SET
            geom = ride_geom,
            geom_z10 = ST_Simplify(ride_geom, 0.0005),
            geom_z14 = ST_Simplify(ride_geom, 0.0001)
        WHERE id = NEW.ride_id;
    END IF;
    
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."trigger_build_ride_geometry"() OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."comments" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "ride_id" "text",
    "user_id" "text",
    "comment" "text",
    "user_name" "text" DEFAULT 'unknown'::"text"
);


ALTER TABLE "public"."comments" OWNER TO "postgres";


COMMENT ON TABLE "public"."comments" IS 'store all comments for a given ride created by a given user';



CREATE TABLE IF NOT EXISTS "public"."follows" (
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "user_being_followed" "text" DEFAULT "gen_random_uuid"(),
    "follows_user" "text" DEFAULT "gen_random_uuid"(),
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL
);


ALTER TABLE "public"."follows" OWNER TO "postgres";


COMMENT ON TABLE "public"."follows" IS 'Table showing who is following who';



CREATE TABLE IF NOT EXISTS "public"."likes" (
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "liked_by" "text",
    "ride_id" "text",
    "id" "text" NOT NULL
);


ALTER TABLE "public"."likes" OWNER TO "postgres";


COMMENT ON TABLE "public"."likes" IS 'contains all the likes made by users to posts';



CREATE TABLE IF NOT EXISTS "public"."ride" (
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "user_id" "text",
    "description" "text",
    "location" "text",
    "distance" smallint,
    "top_speed" smallint,
    "likes" smallint,
    "title" "text",
    "is_public" boolean DEFAULT false,
    "started_at" timestamp with time zone,
    "ended_at" timestamp with time zone,
    "id" "text" DEFAULT ''::"text" NOT NULL,
    "images" "text"[],
    "geom" "public"."geometry"(LineString,4326),
    "geom_z10" "public"."geometry"(LineString,4326),
    "geom_z14" "public"."geometry"(LineString,4326)
);


ALTER TABLE "public"."ride" OWNER TO "postgres";


COMMENT ON COLUMN "public"."ride"."started_at" IS 'hen the user pressed record';



COMMENT ON COLUMN "public"."ride"."ended_at" IS 'when teh user pressed STOP';



COMMENT ON COLUMN "public"."ride"."images" IS 'contains uris for all the images associated with a ride';



CREATE TABLE IF NOT EXISTS "public"."ride_data" (
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "timestamp" timestamp with time zone,
    "latitude" double precision,
    "longitude" double precision,
    "altitude" double precision,
    "altitude_accuracy" double precision,
    "heading" real,
    "speed" real,
    "id" "text" DEFAULT ''::"text" NOT NULL,
    "ride_id" "text",
    "true_heading" double precision DEFAULT '-1'::double precision,
    "heading_accuracy" double precision,
    "acceleration_x" double precision DEFAULT '-1'::double precision,
    "acceleration_y" double precision DEFAULT '-1'::double precision,
    "acceleration_z" double precision DEFAULT '-1'::double precision,
    "horizontal_accuracy" double precision DEFAULT '-1'::double precision,
    "vertical_accuracy" double precision DEFAULT '-1'::double precision,
    "accuracy" double precision DEFAULT '-1'::double precision
);


ALTER TABLE "public"."ride_data" OWNER TO "postgres";


COMMENT ON TABLE "public"."ride_data" IS 'GPS points of the ride';



COMMENT ON COLUMN "public"."ride_data"."altitude_accuracy" IS 'gps accuracy in meters';



COMMENT ON COLUMN "public"."ride_data"."heading" IS 'heading in degrees';



COMMENT ON COLUMN "public"."ride_data"."speed" IS 'speed in m/s';



COMMENT ON COLUMN "public"."ride_data"."true_heading" IS 'magnetic compass heading 0->360 degrees';



COMMENT ON COLUMN "public"."ride_data"."heading_accuracy" IS 'compass accuracy in degrees, ie +-15 degrees';



COMMENT ON COLUMN "public"."ride_data"."acceleration_x" IS 'acceleration in x axis m/s**2';



COMMENT ON COLUMN "public"."ride_data"."acceleration_y" IS 'acceleration on y axis m/s**2';



COMMENT ON COLUMN "public"."ride_data"."acceleration_z" IS 'acceleration on z axis m/s**2';



COMMENT ON COLUMN "public"."ride_data"."horizontal_accuracy" IS 'measures the gps accuracy on the x-y plane in meters (for instance 20 meters accuracy)';



COMMENT ON COLUMN "public"."ride_data"."vertical_accuracy" IS 'measures the gps altitude precision in meters';



COMMENT ON COLUMN "public"."ride_data"."accuracy" IS 'hinestly dont knwo what this accuracy entails';



CREATE TABLE IF NOT EXISTS "public"."rides_at_trails" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "ride_id" "text" DEFAULT "gen_random_uuid"(),
    "trail_id" "uuid" DEFAULT "gen_random_uuid"()
);


ALTER TABLE "public"."rides_at_trails" OWNER TO "postgres";


COMMENT ON TABLE "public"."rides_at_trails" IS 'maps ride to trails, allowing one ride to take place over multiple trails';



CREATE TABLE IF NOT EXISTS "public"."trails" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "name" "text" DEFAULT ''::"text",
    "description" "text" DEFAULT ''::"text",
    "difficulty" "text",
    "style" "text",
    "coordinates" "jsonb",
    "created_by" "text" DEFAULT ''::"text",
    "geom" "public"."geometry"(LineString,4326),
    "geom_z10" "public"."geometry"(LineString,4326),
    "geom_z14" "public"."geometry"(LineString,4326)
);


ALTER TABLE "public"."trails" OWNER TO "postgres";


COMMENT ON TABLE "public"."trails" IS 'contains gps data of all named trails available for the app';



CREATE TABLE IF NOT EXISTS "public"."users" (
    "id" "text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "firstname" "text",
    "lastname" "text",
    "email" "text",
    "nationality" "text",
    "profile_image_url" "text",
    "bio" "text",
    "location" "text",
    "cover_image_url" "text",
    "apple_sub" "text",
    "unit_system" "text" DEFAULT 'metric' NOT NULL,
    "fullname" "text" GENERATED ALWAYS AS ("lower"(TRIM(BOTH FROM (("firstname" || ' '::"text") || "lastname")))) STORED
);


ALTER TABLE "public"."users" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."waitlist" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "email" "text" NOT NULL UNIQUE,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."waitlist" OWNER TO "postgres";


COMMENT ON TABLE "public"."waitlist" IS 'stores emails for the singletrack waitlist';




ALTER TABLE ONLY "public"."comments"
    ADD CONSTRAINT "comments_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."follows"
    ADD CONSTRAINT "follows_id_key" UNIQUE ("id");



ALTER TABLE ONLY "public"."follows"
    ADD CONSTRAINT "follows_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."likes"
    ADD CONSTRAINT "likes_id_key" UNIQUE ("id");



ALTER TABLE ONLY "public"."likes"
    ADD CONSTRAINT "likes_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."ride_data"
    ADD CONSTRAINT "ride_data_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."ride"
    ADD CONSTRAINT "ride_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."ride"
    ADD CONSTRAINT "ride_ride_id_key" UNIQUE ("id");



ALTER TABLE ONLY "public"."ride"
    ADD CONSTRAINT "ride_ride_id_key1" UNIQUE ("id");



ALTER TABLE ONLY "public"."ride"
    ADD CONSTRAINT "ride_ride_id_key2" UNIQUE ("id");



ALTER TABLE ONLY "public"."rides_at_trails"
    ADD CONSTRAINT "rides_at_trails_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."trails"
    ADD CONSTRAINT "trails_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."users"
    ADD CONSTRAINT "users_pkey" PRIMARY KEY ("id");


ALTER TABLE ONLY "public"."waitlist"
    ADD CONSTRAINT "waitlist_pkey" PRIMARY KEY ("id");



CREATE INDEX "idx_ride_geom_z10" ON "public"."ride" USING "gist" ("geom_z10");



CREATE INDEX "idx_ride_geom_z14" ON "public"."ride" USING "gist" ("geom_z14");



CREATE INDEX "idx_trails_difficulty" ON "public"."trails" USING "btree" ("difficulty");



CREATE INDEX "idx_trails_geom" ON "public"."trails" USING "gist" ("geom");



CREATE INDEX "idx_trails_geom_gist" ON "public"."trails" USING "gist" ("geom");



CREATE INDEX "idx_trails_geom_z10" ON "public"."trails" USING "gist" ("geom_z10");



CREATE INDEX "idx_trails_geom_z14" ON "public"."trails" USING "gist" ("geom_z14");



CREATE INDEX "idx_trails_style" ON "public"."trails" USING "btree" ("style");



CREATE INDEX "idx_users_fullname" ON "public"."users" USING "gin" ("fullname" "public"."gin_trgm_ops");



CREATE OR REPLACE TRIGGER "ride_data_geometry_trigger" AFTER INSERT ON "public"."ride_data" FOR EACH ROW EXECUTE FUNCTION "public"."trigger_build_ride_geometry"();



CREATE OR REPLACE TRIGGER "trail_geom_trigger" BEFORE INSERT OR UPDATE OF "coordinates" ON "public"."trails" FOR EACH ROW EXECUTE FUNCTION "public"."sync_trail_geom_from_coordinates"();



ALTER TABLE ONLY "public"."comments"
    ADD CONSTRAINT "comments_ride_id_fkey" FOREIGN KEY ("ride_id") REFERENCES "public"."ride"("id") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."comments"
    ADD CONSTRAINT "comments_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id");



ALTER TABLE ONLY "public"."follows"
    ADD CONSTRAINT "follows_follows_user_fkey" FOREIGN KEY ("follows_user") REFERENCES "public"."users"("id") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."follows"
    ADD CONSTRAINT "follows_user_being_followed_fkey" FOREIGN KEY ("user_being_followed") REFERENCES "public"."users"("id") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."likes"
    ADD CONSTRAINT "likes_liked_by_fkey" FOREIGN KEY ("liked_by") REFERENCES "public"."users"("id") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."likes"
    ADD CONSTRAINT "likes_ride_id_fkey" FOREIGN KEY ("ride_id") REFERENCES "public"."ride"("id") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."ride_data"
    ADD CONSTRAINT "ride_data_ride_id_fkey" FOREIGN KEY ("ride_id") REFERENCES "public"."ride"("id") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."ride"
    ADD CONSTRAINT "ride_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."rides_at_trails"
    ADD CONSTRAINT "rides_at_trails_ride_id_fkey" FOREIGN KEY ("ride_id") REFERENCES "public"."ride"("id") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."rides_at_trails"
    ADD CONSTRAINT "rides_at_trails_trail_id_fkey" FOREIGN KEY ("trail_id") REFERENCES "public"."trails"("id") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."trails"
    ADD CONSTRAINT "trails_created_by_fkey" FOREIGN KEY ("created_by") REFERENCES "public"."users"("id");



GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";



GRANT ALL ON FUNCTION "public"."add_like"("liked_by_user_id" "text", "liked_post_ride_id" "text") TO "anon";
GRANT ALL ON FUNCTION "public"."add_like"("liked_by_user_id" "text", "liked_post_ride_id" "text") TO "authenticated";
GRANT ALL ON FUNCTION "public"."add_like"("liked_by_user_id" "text", "liked_post_ride_id" "text") TO "service_role";



GRANT ALL ON FUNCTION "public"."build_ride_geometry"("p_ride_id" "text") TO "anon";
GRANT ALL ON FUNCTION "public"."build_ride_geometry"("p_ride_id" "text") TO "authenticated";
GRANT ALL ON FUNCTION "public"."build_ride_geometry"("p_ride_id" "text") TO "service_role";



GRANT ALL ON FUNCTION "public"."coordinates_to_linestring"("coords_json" "jsonb") TO "anon";
GRANT ALL ON FUNCTION "public"."coordinates_to_linestring"("coords_json" "jsonb") TO "authenticated";
GRANT ALL ON FUNCTION "public"."coordinates_to_linestring"("coords_json" "jsonb") TO "service_role";



GRANT ALL ON FUNCTION "public"."get_all_trails_with_best_times"() TO "anon";
GRANT ALL ON FUNCTION "public"."get_all_trails_with_best_times"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_all_trails_with_best_times"() TO "service_role";



GRANT ALL ON FUNCTION "public"."get_friends_feed"("input_user_id" "text", "number_of_posts" integer, "post_offset" integer) TO "anon";
GRANT ALL ON FUNCTION "public"."get_friends_feed"("input_user_id" "text", "number_of_posts" integer, "post_offset" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_friends_feed"("input_user_id" "text", "number_of_posts" integer, "post_offset" integer) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_latest_posts"("number_of_posts" integer, "post_offset" integer) TO "anon";
GRANT ALL ON FUNCTION "public"."get_latest_posts"("number_of_posts" integer, "post_offset" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_latest_posts"("number_of_posts" integer, "post_offset" integer) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_leaderboard_view_for_user"("p_user_id" "text", "p_trail_id" "uuid", "max_limit" integer) TO "anon";
GRANT ALL ON FUNCTION "public"."get_leaderboard_view_for_user"("p_user_id" "text", "p_trail_id" "uuid", "max_limit" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_leaderboard_view_for_user"("p_user_id" "text", "p_trail_id" "uuid", "max_limit" integer) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_my_latest_post"("user_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."get_my_latest_post"("user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_my_latest_post"("user_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."get_my_posts"("user_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."get_my_posts"("user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_my_posts"("user_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."get_my_posts"("input_user_id" "text", "number_of_posts" integer, "post_offset" integer) TO "anon";
GRANT ALL ON FUNCTION "public"."get_my_posts"("input_user_id" "text", "number_of_posts" integer, "post_offset" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_my_posts"("input_user_id" "text", "number_of_posts" integer, "post_offset" integer) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_rides_in_tile"("tile_z" integer, "tile_x" integer, "tile_y" integer) TO "anon";
GRANT ALL ON FUNCTION "public"."get_rides_in_tile"("tile_z" integer, "tile_x" integer, "tile_y" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_rides_in_tile"("tile_z" integer, "tile_x" integer, "tile_y" integer) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_rides_within_distance"("start_lat" double precision, "start_lng" double precision, "distance_meters" double precision) TO "anon";
GRANT ALL ON FUNCTION "public"."get_rides_within_distance"("start_lat" double precision, "start_lng" double precision, "distance_meters" double precision) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_rides_within_distance"("start_lat" double precision, "start_lng" double precision, "distance_meters" double precision) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_trail_at_point"("p_lat" double precision, "p_lng" double precision, "p_tolerance_meters" double precision) TO "anon";
GRANT ALL ON FUNCTION "public"."get_trail_at_point"("p_lat" double precision, "p_lng" double precision, "p_tolerance_meters" double precision) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_trail_at_point"("p_lat" double precision, "p_lng" double precision, "p_tolerance_meters" double precision) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_trail_leaderboard"("trail_id" "uuid", "max_limit" integer, "user_id" "text") TO "anon";
GRANT ALL ON FUNCTION "public"."get_trail_leaderboard"("trail_id" "uuid", "max_limit" integer, "user_id" "text") TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_trail_leaderboard"("trail_id" "uuid", "max_limit" integer, "user_id" "text") TO "service_role";



GRANT ALL ON FUNCTION "public"."get_trail_names_within_distance"("p_lng" double precision, "p_lat" double precision, "p_limit" integer) TO "anon";
GRANT ALL ON FUNCTION "public"."get_trail_names_within_distance"("p_lng" double precision, "p_lat" double precision, "p_limit" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_trail_names_within_distance"("p_lng" double precision, "p_lat" double precision, "p_limit" integer) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_trails_in_bounds"("sw_lng" double precision, "sw_lat" double precision, "ne_lng" double precision, "ne_lat" double precision) TO "anon";
GRANT ALL ON FUNCTION "public"."get_trails_in_bounds"("sw_lng" double precision, "sw_lat" double precision, "ne_lng" double precision, "ne_lat" double precision) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_trails_in_bounds"("sw_lng" double precision, "sw_lat" double precision, "ne_lng" double precision, "ne_lat" double precision) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_trails_in_tile"("tile_z" integer, "tile_x" integer, "tile_y" integer) TO "anon";
GRANT ALL ON FUNCTION "public"."get_trails_in_tile"("tile_z" integer, "tile_x" integer, "tile_y" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_trails_in_tile"("tile_z" integer, "tile_x" integer, "tile_y" integer) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_trails_ridden_by_user"("user_id" "text", "number_of_trails_limit" integer) TO "anon";
GRANT ALL ON FUNCTION "public"."get_trails_ridden_by_user"("user_id" "text", "number_of_trails_limit" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_trails_ridden_by_user"("user_id" "text", "number_of_trails_limit" integer) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_trails_within_distance"("start_lng" double precision, "start_lat" double precision, "distance_meters" integer) TO "anon";
GRANT ALL ON FUNCTION "public"."get_trails_within_distance"("start_lng" double precision, "start_lat" double precision, "distance_meters" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_trails_within_distance"("start_lng" double precision, "start_lat" double precision, "distance_meters" integer) TO "service_role";



GRANT ALL ON FUNCTION "public"."remove_like"("liked_by_user_id" "text", "liked_post_ride_id" "text") TO "anon";
GRANT ALL ON FUNCTION "public"."remove_like"("liked_by_user_id" "text", "liked_post_ride_id" "text") TO "authenticated";
GRANT ALL ON FUNCTION "public"."remove_like"("liked_by_user_id" "text", "liked_post_ride_id" "text") TO "service_role";



GRANT ALL ON FUNCTION "public"."search_users"("q" "text", "lim" integer) TO "anon";
GRANT ALL ON FUNCTION "public"."search_users"("q" "text", "lim" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."search_users"("q" "text", "lim" integer) TO "service_role";



GRANT ALL ON FUNCTION "public"."sync_trail_geom_from_coordinates"() TO "anon";
GRANT ALL ON FUNCTION "public"."sync_trail_geom_from_coordinates"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."sync_trail_geom_from_coordinates"() TO "service_role";



GRANT ALL ON FUNCTION "public"."trigger_build_ride_geometry"() TO "anon";
GRANT ALL ON FUNCTION "public"."trigger_build_ride_geometry"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."trigger_build_ride_geometry"() TO "service_role";



GRANT ALL ON TABLE "public"."comments" TO "anon";
GRANT ALL ON TABLE "public"."comments" TO "authenticated";
GRANT ALL ON TABLE "public"."comments" TO "service_role";



GRANT ALL ON TABLE "public"."follows" TO "anon";
GRANT ALL ON TABLE "public"."follows" TO "authenticated";
GRANT ALL ON TABLE "public"."follows" TO "service_role";



GRANT ALL ON TABLE "public"."likes" TO "anon";
GRANT ALL ON TABLE "public"."likes" TO "authenticated";
GRANT ALL ON TABLE "public"."likes" TO "service_role";



GRANT ALL ON TABLE "public"."ride" TO "anon";
GRANT ALL ON TABLE "public"."ride" TO "authenticated";
GRANT ALL ON TABLE "public"."ride" TO "service_role";



GRANT ALL ON TABLE "public"."ride_data" TO "anon";
GRANT ALL ON TABLE "public"."ride_data" TO "authenticated";
GRANT ALL ON TABLE "public"."ride_data" TO "service_role";



GRANT ALL ON TABLE "public"."rides_at_trails" TO "anon";
GRANT ALL ON TABLE "public"."rides_at_trails" TO "authenticated";
GRANT ALL ON TABLE "public"."rides_at_trails" TO "service_role";



GRANT ALL ON TABLE "public"."trails" TO "anon";
GRANT ALL ON TABLE "public"."trails" TO "authenticated";
GRANT ALL ON TABLE "public"."trails" TO "service_role";



GRANT ALL ON TABLE "public"."users" TO "anon";
GRANT ALL ON TABLE "public"."users" TO "authenticated";
GRANT ALL ON TABLE "public"."users" TO "service_role";



ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "service_role";







-- Notification Service Tables

CREATE TABLE IF NOT EXISTS "public"."user_push_tokens" (
    "id" uuid DEFAULT gen_random_uuid() NOT NULL,
    "user_id" uuid NOT NULL,
    "token" text NOT NULL,
    "created_at" timestamp with time zone DEFAULT now(),
    "updated_at" timestamp with time zone DEFAULT now(),
    PRIMARY KEY ("id"),
    FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE,
    UNIQUE ("token")
);

CREATE TABLE IF NOT EXISTS "public"."notifications" (
    "id" uuid DEFAULT gen_random_uuid() NOT NULL,
    "user_id" uuid NOT NULL,
    "type" text NOT NULL,
    "title" text NOT NULL,
    "body" text NOT NULL,
    "data_json" jsonb,
    "read_status" boolean DEFAULT false,
    "created_at" timestamp with time zone DEFAULT now(),
    PRIMARY KEY ("id"),
    FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE
);
