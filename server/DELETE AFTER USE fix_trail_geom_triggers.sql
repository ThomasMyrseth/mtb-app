-- 1. Drop ALL conflicting/redundant triggers explicitly
DROP TRIGGER IF EXISTS "trail_coords_to_geom_trigger" ON "public"."trails";
DROP TRIGGER IF EXISTS "trail_geom_simplify_trigger" ON "public"."trails";
DROP TRIGGER IF EXISTS "trigger_insert_trail_geometry" ON "public"."trails";
DROP TRIGGER IF EXISTS "trigger_update_trail_geometry" ON "public"."trails";
-- This was the one missing causing the error:
DROP TRIGGER IF EXISTS "trail_geom_trigger" ON "public"."trails";

-- 2. Drop unused functions with CASCADE to catch any other lingering dependencies
DROP FUNCTION IF EXISTS "public"."insert_trail_geometry"() CASCADE;
DROP FUNCTION IF EXISTS "public"."sync_trail_simplified_geom"() CASCADE;
DROP FUNCTION IF EXISTS "public"."update_trail_geom"() CASCADE;
DROP FUNCTION IF EXISTS "public"."update_trail_geometry"() CASCADE;

-- 3. Update the geometry sync function to be robust and handle everything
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

-- 4. Create the single consolidated trigger
CREATE OR REPLACE TRIGGER "trail_geom_trigger" 
BEFORE INSERT OR UPDATE OF "coordinates" ON "public"."trails" 
FOR EACH ROW EXECUTE FUNCTION "public"."sync_trail_geom_from_coordinates"();
