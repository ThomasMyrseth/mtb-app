-- PostGIS Spatial Optimization for MTB Trail Detection
-- Run these commands in your Supabase SQL editor

-- 1. Enable PostGIS extension (if not already enabled)
CREATE EXTENSION IF NOT EXISTS postgis;

-- 2. Add geometry column to trails table for efficient spatial queries
-- This will store the trail path as a PostGIS LineString
ALTER TABLE trails 
ADD COLUMN IF NOT EXISTS geom geometry(LineString, 4326);

-- 3. Create function to convert coordinates JSON to PostGIS geometry
-- This function converts the JSON coordinate array to a proper LineString geometry
CREATE OR REPLACE FUNCTION coordinates_to_linestring(coords_json text)
RETURNS geometry AS $$
DECLARE
    coords_array json;
    point_record json;
    geom_text text;
    points text[];
BEGIN
    -- Parse the JSON coordinates
    coords_array := coords_json::json;
    
    -- Check if we have valid coordinates
    IF json_array_length(coords_array) < 2 THEN
        RETURN NULL;
    END IF;
    
    -- Build array of coordinate points for LineString
    FOR i IN 0..json_array_length(coords_array)-1 LOOP
        point_record := json_array_element(coords_array, i);
        points := points || (json_array_element(point_record, 0)::text || ' ' || json_array_element(point_record, 1)::text);
    END LOOP;
    
    -- Create LineString WKT
    geom_text := 'LINESTRING(' || array_to_string(points, ',') || ')';
    
    -- Return as PostGIS geometry
    RETURN ST_GeomFromText(geom_text, 4326);
EXCEPTION
    WHEN OTHERS THEN
        RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- 4. Update existing trails to populate geometry column
-- This converts all existing coordinate JSON to PostGIS geometry
UPDATE trails 
SET geom = coordinates_to_linestring(coordinates)
WHERE coordinates IS NOT NULL 
AND coordinates != '[]' 
AND coordinates != ''
AND geom IS NULL;

-- 5. Create spatial index on geometry column for fast distance queries
CREATE INDEX IF NOT EXISTS idx_trails_geom_gist ON trails USING GIST(geom);

-- 6. Create additional indexes for common queries
CREATE INDEX IF NOT EXISTS idx_trails_difficulty ON trails(difficulty);
CREATE INDEX IF NOT EXISTS idx_trails_style ON trails(style);

-- 7. Create function to get trails within distance of a point
-- This is the core function for spatial queries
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
    coordinates text,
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
            ST_GeogFromWGS84(ST_MakePoint(start_lng, start_lat)),
            ST_GeogFromWGS84(t.geom)
        ) as distance_from_start
    FROM trails t
    WHERE t.geom IS NOT NULL
    AND ST_DWithin(
        ST_GeogFromWGS84(ST_MakePoint(start_lng, start_lat)),
        ST_GeogFromWGS84(t.geom),
        distance_meters
    )
    ORDER BY distance_from_start ASC;
END;
$$ LANGUAGE plpgsql;

-- 8. Create function to get trails within a bounding box
-- Useful for map viewport queries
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
    coordinates text,
    created_at timestamp with time zone,
    created_by uuid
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

-- 9. Create trigger to automatically update geometry when coordinates change
CREATE OR REPLACE FUNCTION update_trail_geometry()
RETURNS TRIGGER AS $$
BEGIN
    -- Update geometry when coordinates are modified
    IF NEW.coordinates IS DISTINCT FROM OLD.coordinates THEN
        NEW.geom := coordinates_to_linestring(NEW.coordinates);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create the trigger
DROP TRIGGER IF EXISTS trigger_update_trail_geometry ON trails;
CREATE TRIGGER trigger_update_trail_geometry
    BEFORE UPDATE ON trails
    FOR EACH ROW
    EXECUTE FUNCTION update_trail_geometry();

-- 10. Create trigger for new trail inserts
CREATE OR REPLACE FUNCTION insert_trail_geometry()
RETURNS TRIGGER AS $$
BEGIN
    -- Set geometry for new trails
    NEW.geom := coordinates_to_linestring(NEW.coordinates);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create the insert trigger
DROP TRIGGER IF EXISTS trigger_insert_trail_geometry ON trails;
CREATE TRIGGER trigger_insert_trail_geometry
    BEFORE INSERT ON trails
    FOR EACH ROW
    EXECUTE FUNCTION insert_trail_geometry();

-- Verification queries (run these to test)
-- SELECT PostGIS version
SELECT PostGIS_Version();

-- Count trails with geometry
SELECT 
    COUNT(*) as total_trails,
    COUNT(geom) as trails_with_geometry,
    COUNT(CASE WHEN geom IS NULL THEN 1 END) as trails_without_geometry
FROM trails;

-- Test spatial query with sample coordinates (adjust coordinates for your area)
-- Example: trails within 5km of coordinates 10.4036, 63.4259 (Trondheim, Norway)
SELECT COUNT(*) as trails_within_5km
FROM get_trails_within_distance(10.4036, 63.4259, 5000);