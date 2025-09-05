-- 1. Enable PostGIS extension (if not already enabled)
CREATE EXTENSION IF NOT EXISTS postgis;

-- Drop the existing function
  DROP FUNCTION get_trails_in_bounds(double precision, double 
  precision, double precision, double precision);
  
-- 2. Add geometry column to trails table for efficient spatial queries
ALTER TABLE trails 
ADD COLUMN IF NOT EXISTS geom geometry(LineString, 4326);

-- 3. Function to convert coordinates JSONB to PostGIS LineString geometry safely
CREATE OR REPLACE FUNCTION coordinates_to_linestring(coords_json jsonb)
RETURNS geometry AS $$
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
$$ LANGUAGE plpgsql;

-- 4. Update existing trails to populate geometry column safely
UPDATE trails 
SET geom = coordinates_to_linestring(coordinates)
WHERE coordinates IS NOT NULL
  AND jsonb_typeof(coordinates) = 'array'
  AND jsonb_array_length(coordinates) > 1
  AND geom IS NULL;

-- 5. Create spatial index on geometry column
CREATE INDEX IF NOT EXISTS idx_trails_geom_gist ON trails USING GIST(geom);

-- 6. Additional indexes for common queries
CREATE INDEX IF NOT EXISTS idx_trails_difficulty ON trails(difficulty);
CREATE INDEX IF NOT EXISTS idx_trails_style ON trails(style);

-- 7. Function: get trails within distance of a point
CREATE OR REPLACE FUNCTION get_trails_within_distance(
    start_lng double precision,
    start_lat double precision, 
    distance_meters integer DEFAULT 10000
)
RETURNS TABLE(
    id uuid,
    name text,
    description text,
    difficulty text,
    style text,
    coordinates jsonb,
    created_at timestamp with time zone,
    created_by text,
    distance_from_start double precision
) AS $$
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
$$ LANGUAGE plpgsql;

-- 8. Function: get trails within bounding box
CREATE OR REPLACE FUNCTION get_trails_in_bounds(
    sw_lng double precision,
    sw_lat double precision,
    ne_lng double precision, 
    ne_lat double precision
)
RETURNS TABLE(
    id uuid,
    name text,
    description text,
    difficulty text,
    style text,
    coordinates jsonb,
    created_at timestamp with time zone,
    created_by text
) AS $$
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
$$ LANGUAGE plpgsql;

-- 9. Trigger: auto-update geometry on coordinate change
CREATE OR REPLACE FUNCTION update_trail_geometry()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.coordinates IS DISTINCT FROM OLD.coordinates THEN
        NEW.geom := coordinates_to_linestring(NEW.coordinates);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_update_trail_geometry ON trails;
CREATE TRIGGER trigger_update_trail_geometry
    BEFORE UPDATE ON trails
    FOR EACH ROW
    EXECUTE FUNCTION update_trail_geometry();

-- 10. Trigger: set geometry on new inserts
CREATE OR REPLACE FUNCTION insert_trail_geometry()
RETURNS TRIGGER AS $$
BEGIN
    NEW.geom := coordinates_to_linestring(NEW.coordinates);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_insert_trail_geometry ON trails;
CREATE TRIGGER trigger_insert_trail_geometry
    BEFORE INSERT ON trails
    FOR EACH ROW
    EXECUTE FUNCTION insert_trail_geometry();

-- 11. Verification queries
SELECT PostGIS_Version();

SELECT 
    COUNT(*) as total_trails,
    COUNT(geom) as trails_with_geometry,
    COUNT(CASE WHEN geom IS NULL THEN 1 END) as trails_without_geometry
FROM trails;

-- Example: trails within 5km of Trondheim
SELECT COUNT(*) as trails_within_5km
FROM get_trails_within_distance(10.4036, 63.4259, 1000);