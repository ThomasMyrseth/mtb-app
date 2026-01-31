-- Migration: Add simplified geometry columns for tile rendering
-- Run this against your Supabase/PostgreSQL database

-- Add pre-simplified geometry columns for different zoom levels
ALTER TABLE public.trails
  ADD COLUMN IF NOT EXISTS geom_z10 geometry(LineString, 4326),
  ADD COLUMN IF NOT EXISTS geom_z14 geometry(LineString, 4326);

-- GIST indexes for efficient tile queries
CREATE INDEX IF NOT EXISTS idx_trails_geom_z10 ON trails USING GIST(geom_z10);
CREATE INDEX IF NOT EXISTS idx_trails_geom_z14 ON trails USING GIST(geom_z14);

-- ============================================================================
-- Function to convert coordinates JSONB to geom (and simplified versions)
-- This is the PRIMARY trigger - converts [lng, lat] arrays to PostGIS geometry
-- ============================================================================
CREATE OR REPLACE FUNCTION sync_trail_geom_from_coordinates() RETURNS TRIGGER AS $$
DECLARE
  point_list text[];
  i integer;
  coord jsonb;
BEGIN
  -- Only process if coordinates exist and have at least 2 points
  IF NEW.coordinates IS NOT NULL AND jsonb_array_length(NEW.coordinates) >= 2 THEN
    -- Build array of 'lng lat' strings
    FOR i IN 0..jsonb_array_length(NEW.coordinates)-1 LOOP
      coord := NEW.coordinates->i;
      point_list := array_append(point_list,
        (coord->>0) || ' ' || (coord->>1)
      );
    END LOOP;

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
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger for coordinates -> geom sync (fires on INSERT or UPDATE of coordinates)
DROP TRIGGER IF EXISTS trail_coords_to_geom_trigger ON trails;
CREATE TRIGGER trail_coords_to_geom_trigger
  BEFORE INSERT OR UPDATE OF coordinates ON trails
  FOR EACH ROW EXECUTE FUNCTION sync_trail_geom_from_coordinates();

-- ============================================================================
-- Legacy trigger for when geom is set directly (e.g., manual SQL inserts)
-- ============================================================================
CREATE OR REPLACE FUNCTION sync_trail_simplified_geom() RETURNS TRIGGER AS $$
BEGIN
  -- z10: ~50m tolerance (zoom levels 8-11)
  NEW.geom_z10 := ST_Simplify(NEW.geom, 0.0005);
  -- z14: ~10m tolerance (zoom levels 12-18)
  NEW.geom_z14 := ST_Simplify(NEW.geom, 0.0001);
  RETURN NEW;
END; $$ LANGUAGE plpgsql;

-- Trigger to automatically simplify geometry when geom is set directly
DROP TRIGGER IF EXISTS trail_geom_simplify_trigger ON trails;
CREATE TRIGGER trail_geom_simplify_trigger
  BEFORE INSERT OR UPDATE OF geom ON trails
  FOR EACH ROW EXECUTE FUNCTION sync_trail_simplified_geom();

-- Function to get trails intersecting a tile bounding box
-- Returns appropriate geometry based on zoom level
CREATE OR REPLACE FUNCTION get_trails_in_tile(
  tile_z INTEGER,
  tile_x INTEGER,
  tile_y INTEGER
) RETURNS TABLE (
  id UUID,
  name TEXT,
  difficulty TEXT,
  style TEXT,
  coordinates JSONB,
  geom_wkt TEXT
) AS $$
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
$$ LANGUAGE plpgsql;

-- Function to find nearest trail to a point (for tap selection)
CREATE OR REPLACE FUNCTION get_trail_at_point(
  p_lat FLOAT,
  p_lng FLOAT,
  p_tolerance_meters FLOAT DEFAULT 50.0
) RETURNS TABLE (
  id UUID,
  name TEXT,
  description TEXT,
  difficulty TEXT,
  style TEXT,
  coordinates JSONB,
  distance_meters FLOAT
) AS $$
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
$$ LANGUAGE plpgsql;
