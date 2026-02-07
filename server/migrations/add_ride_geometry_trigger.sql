-- Migration: Add trigger to automatically build ride geometry after ride_data insert
-- This ensures geometry is built AFTER ride_data is committed to the database

-- 1. Create a trigger function that builds geometry for a ride
--    This is called AFTER ride_data is inserted, ensuring data is visible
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

-- 2. Create the trigger on ride_data table
--    Use AFTER INSERT to ensure the data is committed and visible
--    Use FOR EACH STATEMENT to run once per batch insert (more efficient)
DROP TRIGGER IF EXISTS "ride_data_geometry_trigger" ON "public"."ride_data";

CREATE TRIGGER "ride_data_geometry_trigger"
AFTER INSERT ON "public"."ride_data"
FOR EACH ROW
EXECUTE FUNCTION "public"."trigger_build_ride_geometry"();

-- Note: FOR EACH ROW is used instead of FOR EACH STATEMENT because
-- we need access to NEW.ride_id. The trigger will run for each row but
-- since all rows in a batch have the same ride_id, the geometry will
-- be rebuilt multiple times (last one wins). This is fine for correctness.
-- 
-- For better performance on large batches, you could use a deferred trigger
-- or call build_ride_geometry manually after batch inserts.
