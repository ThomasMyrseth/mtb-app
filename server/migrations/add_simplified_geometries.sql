-- Migration: Add simplified geometry columns for tile rendering
-- Run this against your Supabase/PostgreSQL database

-- Add pre-simplified geometry columns for different zoom levels
ALTER TABLE public.trails
  ADD COLUMN IF NOT EXISTS geom_z10 geometry(LineString, 4326),
  ADD COLUMN IF NOT EXISTS geom_z14 geometry(LineString, 4326);

-- GIST indexes for efficient tile queries
CREATE INDEX IF NOT EXISTS idx_trails_geom_z10 ON trails USING GIST(geom_z10);
CREATE INDEX IF NOT EXISTS idx_trails_geom_z14 ON trails USING GIST(geom_z14);

-- Function to auto-populate simplified geometries when geom changes
CREATE OR REPLACE FUNCTION sync_trail_simplified_geom() RETURNS TRIGGER AS $$
BEGIN
  -- z10: ~50m tolerance (zoom levels 8-11)
  NEW.geom_z10 := ST_Simplify(NEW.geom, 0.0005);
  -- z14: ~10m tolerance (zoom levels 12-18)
  NEW.geom_z14 := ST_Simplify(NEW.geom, 0.0001);
  RETURN NEW;
END; $$ LANGUAGE plpgsql;

-- Trigger to automatically simplify geometry on insert/update
DROP TRIGGER IF EXISTS trail_geom_simplify_trigger ON trails;
CREATE TRIGGER trail_geom_simplify_trigger
  BEFORE INSERT OR UPDATE OF geom ON trails
  FOR EACH ROW EXECUTE FUNCTION sync_trail_simplified_geom();

-- Backfill existing trails (this triggers the function for each row)
UPDATE trails SET geom = geom WHERE geom IS NOT NULL;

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
