--
-- PostgreSQL database dump
--

\restrict c5321SUAA0Eo8cRKmMOb3ZZcnQ2kTeskP5bTB2wLr8beoPa9xd4o1OeCcg8Z5J3

-- Dumped from database version 17.4
-- Dumped by pg_dump version 17.8 (Homebrew)

-- Started on 2026-04-13 21:56:46 CEST

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 126 (class 2615 OID 17004)
-- Name: auth; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA auth;


--
-- TOC entry 11 (class 2615 OID 17005)
-- Name: extensions; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA extensions;


--
-- TOC entry 22 (class 2615 OID 17006)
-- Name: graphql; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA graphql;


--
-- TOC entry 21 (class 2615 OID 17007)
-- Name: graphql_public; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA graphql_public;


--
-- TOC entry 15 (class 2615 OID 17008)
-- Name: pgbouncer; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA pgbouncer;


--
-- TOC entry 19 (class 2615 OID 17009)
-- Name: realtime; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA realtime;


--
-- TOC entry 127 (class 2615 OID 17010)
-- Name: storage; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA storage;


--
-- TOC entry 20 (class 2615 OID 17011)
-- Name: vault; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA vault;


--
-- TOC entry 6 (class 3079 OID 17667)
-- Name: pg_graphql; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_graphql WITH SCHEMA graphql;


--
-- TOC entry 5380 (class 0 OID 0)
-- Dependencies: 6
-- Name: EXTENSION pg_graphql; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_graphql IS 'pg_graphql: GraphQL support';


--
-- TOC entry 4 (class 3079 OID 17022)
-- Name: pg_stat_statements; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_stat_statements WITH SCHEMA extensions;


--
-- TOC entry 5381 (class 0 OID 0)
-- Dependencies: 4
-- Name: EXTENSION pg_stat_statements; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_stat_statements IS 'track planning and execution statistics of all SQL statements executed';


--
-- TOC entry 7 (class 3079 OID 169829)
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- TOC entry 5382 (class 0 OID 0)
-- Dependencies: 7
-- Name: EXTENSION pg_trgm; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_trgm IS 'text similarity measurement and index searching based on trigrams';


--
-- TOC entry 3 (class 3079 OID 17059)
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;


--
-- TOC entry 5383 (class 0 OID 0)
-- Dependencies: 3
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- TOC entry 8 (class 3079 OID 69011)
-- Name: postgis; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA public;


--
-- TOC entry 5384 (class 0 OID 0)
-- Dependencies: 8
-- Name: EXTENSION postgis; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION postgis IS 'PostGIS geometry and geography spatial types and functions';


--
-- TOC entry 5 (class 3079 OID 17096)
-- Name: supabase_vault; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS supabase_vault WITH SCHEMA vault;


--
-- TOC entry 5385 (class 0 OID 0)
-- Dependencies: 5
-- Name: EXTENSION supabase_vault; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION supabase_vault IS 'Supabase Vault Extension';


--
-- TOC entry 2 (class 3079 OID 17119)
-- Name: uuid-ossp; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA extensions;


--
-- TOC entry 5386 (class 0 OID 0)
-- Dependencies: 2
-- Name: EXTENSION "uuid-ossp"; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION "uuid-ossp" IS 'generate universally unique identifiers (UUIDs)';


--
-- TOC entry 1946 (class 1247 OID 17131)
-- Name: aal_level; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.aal_level AS ENUM (
    'aal1',
    'aal2',
    'aal3'
);


--
-- TOC entry 1949 (class 1247 OID 17138)
-- Name: code_challenge_method; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.code_challenge_method AS ENUM (
    's256',
    'plain'
);


--
-- TOC entry 1952 (class 1247 OID 17144)
-- Name: factor_status; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.factor_status AS ENUM (
    'unverified',
    'verified'
);


--
-- TOC entry 1955 (class 1247 OID 17150)
-- Name: factor_type; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.factor_type AS ENUM (
    'totp',
    'webauthn',
    'phone'
);


--
-- TOC entry 2105 (class 1247 OID 117307)
-- Name: oauth_authorization_status; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.oauth_authorization_status AS ENUM (
    'pending',
    'approved',
    'denied',
    'expired'
);


--
-- TOC entry 2117 (class 1247 OID 117379)
-- Name: oauth_client_type; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.oauth_client_type AS ENUM (
    'public',
    'confidential'
);


--
-- TOC entry 2054 (class 1247 OID 64562)
-- Name: oauth_registration_type; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.oauth_registration_type AS ENUM (
    'dynamic',
    'manual'
);


--
-- TOC entry 2108 (class 1247 OID 117316)
-- Name: oauth_response_type; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.oauth_response_type AS ENUM (
    'code'
);


--
-- TOC entry 1958 (class 1247 OID 17158)
-- Name: one_time_token_type; Type: TYPE; Schema: auth; Owner: -
--

CREATE TYPE auth.one_time_token_type AS ENUM (
    'confirmation_token',
    'reauthentication_token',
    'recovery_token',
    'email_change_token_new',
    'email_change_token_current',
    'phone_change_token'
);


--
-- TOC entry 1961 (class 1247 OID 17172)
-- Name: action; Type: TYPE; Schema: realtime; Owner: -
--

CREATE TYPE realtime.action AS ENUM (
    'INSERT',
    'UPDATE',
    'DELETE',
    'TRUNCATE',
    'ERROR'
);


--
-- TOC entry 1964 (class 1247 OID 17184)
-- Name: equality_op; Type: TYPE; Schema: realtime; Owner: -
--

CREATE TYPE realtime.equality_op AS ENUM (
    'eq',
    'neq',
    'lt',
    'lte',
    'gt',
    'gte',
    'in'
);


--
-- TOC entry 1967 (class 1247 OID 17201)
-- Name: user_defined_filter; Type: TYPE; Schema: realtime; Owner: -
--

CREATE TYPE realtime.user_defined_filter AS (
	column_name text,
	op realtime.equality_op,
	value text
);


--
-- TOC entry 1970 (class 1247 OID 17204)
-- Name: wal_column; Type: TYPE; Schema: realtime; Owner: -
--

CREATE TYPE realtime.wal_column AS (
	name text,
	type_name text,
	type_oid oid,
	value jsonb,
	is_pkey boolean,
	is_selectable boolean
);


--
-- TOC entry 1973 (class 1247 OID 17207)
-- Name: wal_rls; Type: TYPE; Schema: realtime; Owner: -
--

CREATE TYPE realtime.wal_rls AS (
	wal jsonb,
	is_rls_enabled boolean,
	subscription_ids uuid[],
	errors text[]
);


--
-- TOC entry 2087 (class 1247 OID 62338)
-- Name: buckettype; Type: TYPE; Schema: storage; Owner: -
--

CREATE TYPE storage.buckettype AS ENUM (
    'STANDARD',
    'ANALYTICS',
    'VECTOR'
);


--
-- TOC entry 905 (class 1255 OID 17208)
-- Name: email(); Type: FUNCTION; Schema: auth; Owner: -
--

CREATE FUNCTION auth.email() RETURNS text
    LANGUAGE sql STABLE
    AS $$
  select 
  coalesce(
    nullif(current_setting('request.jwt.claim.email', true), ''),
    (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'email')
  )::text
$$;


--
-- TOC entry 5387 (class 0 OID 0)
-- Dependencies: 905
-- Name: FUNCTION email(); Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON FUNCTION auth.email() IS 'Deprecated. Use auth.jwt() -> ''email'' instead.';


--
-- TOC entry 908 (class 1255 OID 17209)
-- Name: jwt(); Type: FUNCTION; Schema: auth; Owner: -
--

CREATE FUNCTION auth.jwt() RETURNS jsonb
    LANGUAGE sql STABLE
    AS $$
  select 
    coalesce(
        nullif(current_setting('request.jwt.claim', true), ''),
        nullif(current_setting('request.jwt.claims', true), '')
    )::jsonb
$$;


--
-- TOC entry 1097 (class 1255 OID 17210)
-- Name: role(); Type: FUNCTION; Schema: auth; Owner: -
--

CREATE FUNCTION auth.role() RETURNS text
    LANGUAGE sql STABLE
    AS $$
  select 
  coalesce(
    nullif(current_setting('request.jwt.claim.role', true), ''),
    (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role')
  )::text
$$;


--
-- TOC entry 5388 (class 0 OID 0)
-- Dependencies: 1097
-- Name: FUNCTION role(); Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON FUNCTION auth.role() IS 'Deprecated. Use auth.jwt() -> ''role'' instead.';


--
-- TOC entry 778 (class 1255 OID 17211)
-- Name: uid(); Type: FUNCTION; Schema: auth; Owner: -
--

CREATE FUNCTION auth.uid() RETURNS uuid
    LANGUAGE sql STABLE
    AS $$
  select 
  coalesce(
    nullif(current_setting('request.jwt.claim.sub', true), ''),
    (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')
  )::uuid
$$;


--
-- TOC entry 5389 (class 0 OID 0)
-- Dependencies: 778
-- Name: FUNCTION uid(); Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON FUNCTION auth.uid() IS 'Deprecated. Use auth.jwt() -> ''sub'' instead.';


--
-- TOC entry 1012 (class 1255 OID 17212)
-- Name: grant_pg_cron_access(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.grant_pg_cron_access() RETURNS event_trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF EXISTS (
    SELECT
    FROM pg_event_trigger_ddl_commands() AS ev
    JOIN pg_extension AS ext
    ON ev.objid = ext.oid
    WHERE ext.extname = 'pg_cron'
  )
  THEN
    grant usage on schema cron to postgres with grant option;

    alter default privileges in schema cron grant all on tables to postgres with grant option;
    alter default privileges in schema cron grant all on functions to postgres with grant option;
    alter default privileges in schema cron grant all on sequences to postgres with grant option;

    alter default privileges for user supabase_admin in schema cron grant all
        on sequences to postgres with grant option;
    alter default privileges for user supabase_admin in schema cron grant all
        on tables to postgres with grant option;
    alter default privileges for user supabase_admin in schema cron grant all
        on functions to postgres with grant option;

    grant all privileges on all tables in schema cron to postgres with grant option;
    revoke all on table cron.job from postgres;
    grant select on table cron.job to postgres with grant option;
  END IF;
END;
$$;


--
-- TOC entry 5390 (class 0 OID 0)
-- Dependencies: 1012
-- Name: FUNCTION grant_pg_cron_access(); Type: COMMENT; Schema: extensions; Owner: -
--

COMMENT ON FUNCTION extensions.grant_pg_cron_access() IS 'Grants access to pg_cron';


--
-- TOC entry 1058 (class 1255 OID 17213)
-- Name: grant_pg_graphql_access(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.grant_pg_graphql_access() RETURNS event_trigger
    LANGUAGE plpgsql
    AS $_$
DECLARE
    func_is_graphql_resolve bool;
BEGIN
    func_is_graphql_resolve = (
        SELECT n.proname = 'resolve'
        FROM pg_event_trigger_ddl_commands() AS ev
        LEFT JOIN pg_catalog.pg_proc AS n
        ON ev.objid = n.oid
    );

    IF func_is_graphql_resolve
    THEN
        -- Update public wrapper to pass all arguments through to the pg_graphql resolve func
        DROP FUNCTION IF EXISTS graphql_public.graphql;
        create or replace function graphql_public.graphql(
            "operationName" text default null,
            query text default null,
            variables jsonb default null,
            extensions jsonb default null
        )
            returns jsonb
            language sql
        as $$
            select graphql.resolve(
                query := query,
                variables := coalesce(variables, '{}'),
                "operationName" := "operationName",
                extensions := extensions
            );
        $$;

        -- This hook executes when `graphql.resolve` is created. That is not necessarily the last
        -- function in the extension so we need to grant permissions on existing entities AND
        -- update default permissions to any others that are created after `graphql.resolve`
        grant usage on schema graphql to postgres, anon, authenticated, service_role;
        grant select on all tables in schema graphql to postgres, anon, authenticated, service_role;
        grant execute on all functions in schema graphql to postgres, anon, authenticated, service_role;
        grant all on all sequences in schema graphql to postgres, anon, authenticated, service_role;
        alter default privileges in schema graphql grant all on tables to postgres, anon, authenticated, service_role;
        alter default privileges in schema graphql grant all on functions to postgres, anon, authenticated, service_role;
        alter default privileges in schema graphql grant all on sequences to postgres, anon, authenticated, service_role;

        -- Allow postgres role to allow granting usage on graphql and graphql_public schemas to custom roles
        grant usage on schema graphql_public to postgres with grant option;
        grant usage on schema graphql to postgres with grant option;
    END IF;

END;
$_$;


--
-- TOC entry 5391 (class 0 OID 0)
-- Dependencies: 1058
-- Name: FUNCTION grant_pg_graphql_access(); Type: COMMENT; Schema: extensions; Owner: -
--

COMMENT ON FUNCTION extensions.grant_pg_graphql_access() IS 'Grants access to pg_graphql';


--
-- TOC entry 964 (class 1255 OID 17214)
-- Name: grant_pg_net_access(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.grant_pg_net_access() RETURNS event_trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM pg_event_trigger_ddl_commands() AS ev
    JOIN pg_extension AS ext
    ON ev.objid = ext.oid
    WHERE ext.extname = 'pg_net'
  )
  THEN
    IF NOT EXISTS (
      SELECT 1
      FROM pg_roles
      WHERE rolname = 'supabase_functions_admin'
    )
    THEN
      CREATE USER supabase_functions_admin NOINHERIT CREATEROLE LOGIN NOREPLICATION;
    END IF;

    GRANT USAGE ON SCHEMA net TO supabase_functions_admin, postgres, anon, authenticated, service_role;

    IF EXISTS (
      SELECT FROM pg_extension
      WHERE extname = 'pg_net'
      -- all versions in use on existing projects as of 2025-02-20
      -- version 0.12.0 onwards don't need these applied
      AND extversion IN ('0.2', '0.6', '0.7', '0.7.1', '0.8', '0.10.0', '0.11.0')
    ) THEN
      ALTER function net.http_get(url text, params jsonb, headers jsonb, timeout_milliseconds integer) SECURITY DEFINER;
      ALTER function net.http_post(url text, body jsonb, params jsonb, headers jsonb, timeout_milliseconds integer) SECURITY DEFINER;

      ALTER function net.http_get(url text, params jsonb, headers jsonb, timeout_milliseconds integer) SET search_path = net;
      ALTER function net.http_post(url text, body jsonb, params jsonb, headers jsonb, timeout_milliseconds integer) SET search_path = net;

      REVOKE ALL ON FUNCTION net.http_get(url text, params jsonb, headers jsonb, timeout_milliseconds integer) FROM PUBLIC;
      REVOKE ALL ON FUNCTION net.http_post(url text, body jsonb, params jsonb, headers jsonb, timeout_milliseconds integer) FROM PUBLIC;

      GRANT EXECUTE ON FUNCTION net.http_get(url text, params jsonb, headers jsonb, timeout_milliseconds integer) TO supabase_functions_admin, postgres, anon, authenticated, service_role;
      GRANT EXECUTE ON FUNCTION net.http_post(url text, body jsonb, params jsonb, headers jsonb, timeout_milliseconds integer) TO supabase_functions_admin, postgres, anon, authenticated, service_role;
    END IF;
  END IF;
END;
$$;


--
-- TOC entry 5392 (class 0 OID 0)
-- Dependencies: 964
-- Name: FUNCTION grant_pg_net_access(); Type: COMMENT; Schema: extensions; Owner: -
--

COMMENT ON FUNCTION extensions.grant_pg_net_access() IS 'Grants access to pg_net';


--
-- TOC entry 561 (class 1255 OID 17215)
-- Name: pgrst_ddl_watch(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.pgrst_ddl_watch() RETURNS event_trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  cmd record;
BEGIN
  FOR cmd IN SELECT * FROM pg_event_trigger_ddl_commands()
  LOOP
    IF cmd.command_tag IN (
      'CREATE SCHEMA', 'ALTER SCHEMA'
    , 'CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO', 'ALTER TABLE'
    , 'CREATE FOREIGN TABLE', 'ALTER FOREIGN TABLE'
    , 'CREATE VIEW', 'ALTER VIEW'
    , 'CREATE MATERIALIZED VIEW', 'ALTER MATERIALIZED VIEW'
    , 'CREATE FUNCTION', 'ALTER FUNCTION'
    , 'CREATE TRIGGER'
    , 'CREATE TYPE', 'ALTER TYPE'
    , 'CREATE RULE'
    , 'COMMENT'
    )
    -- don't notify in case of CREATE TEMP table or other objects created on pg_temp
    AND cmd.schema_name is distinct from 'pg_temp'
    THEN
      NOTIFY pgrst, 'reload schema';
    END IF;
  END LOOP;
END; $$;


--
-- TOC entry 702 (class 1255 OID 17216)
-- Name: pgrst_drop_watch(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.pgrst_drop_watch() RETURNS event_trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  obj record;
BEGIN
  FOR obj IN SELECT * FROM pg_event_trigger_dropped_objects()
  LOOP
    IF obj.object_type IN (
      'schema'
    , 'table'
    , 'foreign table'
    , 'view'
    , 'materialized view'
    , 'function'
    , 'trigger'
    , 'type'
    , 'rule'
    )
    AND obj.is_temporary IS false -- no pg_temp objects
    THEN
      NOTIFY pgrst, 'reload schema';
    END IF;
  END LOOP;
END; $$;


--
-- TOC entry 858 (class 1255 OID 17217)
-- Name: set_graphql_placeholder(); Type: FUNCTION; Schema: extensions; Owner: -
--

CREATE FUNCTION extensions.set_graphql_placeholder() RETURNS event_trigger
    LANGUAGE plpgsql
    AS $_$
    DECLARE
    graphql_is_dropped bool;
    BEGIN
    graphql_is_dropped = (
        SELECT ev.schema_name = 'graphql_public'
        FROM pg_event_trigger_dropped_objects() AS ev
        WHERE ev.schema_name = 'graphql_public'
    );

    IF graphql_is_dropped
    THEN
        create or replace function graphql_public.graphql(
            "operationName" text default null,
            query text default null,
            variables jsonb default null,
            extensions jsonb default null
        )
            returns jsonb
            language plpgsql
        as $$
            DECLARE
                server_version float;
            BEGIN
                server_version = (SELECT (SPLIT_PART((select version()), ' ', 2))::float);

                IF server_version >= 14 THEN
                    RETURN jsonb_build_object(
                        'errors', jsonb_build_array(
                            jsonb_build_object(
                                'message', 'pg_graphql extension is not enabled.'
                            )
                        )
                    );
                ELSE
                    RETURN jsonb_build_object(
                        'errors', jsonb_build_array(
                            jsonb_build_object(
                                'message', 'pg_graphql is only available on projects running Postgres 14 onwards.'
                            )
                        )
                    );
                END IF;
            END;
        $$;
    END IF;

    END;
$_$;


--
-- TOC entry 5393 (class 0 OID 0)
-- Dependencies: 858
-- Name: FUNCTION set_graphql_placeholder(); Type: COMMENT; Schema: extensions; Owner: -
--

COMMENT ON FUNCTION extensions.set_graphql_placeholder() IS 'Reintroduces placeholder function for graphql_public.graphql';


--
-- TOC entry 798 (class 1255 OID 17218)
-- Name: get_auth(text); Type: FUNCTION; Schema: pgbouncer; Owner: -
--

CREATE FUNCTION pgbouncer.get_auth(p_usename text) RETURNS TABLE(username text, password text)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $_$
begin
    raise debug 'PgBouncer auth request: %', p_usename;

    return query
    select 
        rolname::text, 
        case when rolvaliduntil < now() 
            then null 
            else rolpassword::text 
        end 
    from pg_authid 
    where rolname=$1 and rolcanlogin;
end;
$_$;


--
-- TOC entry 720 (class 1255 OID 420235)
-- Name: add_like(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.add_like(liked_by_user_id text, liked_post_ride_id text) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE ride
    SET likes = likes + 1
    WHERE ride.id = liked_post_ride_id::uuid;

    INSERT INTO likes(id, ride_id, liked_by)
    VALUES (gen_random_uuid(), liked_post_ride_id::uuid, liked_by_user_id::uuid);
END;
$$;


--
-- TOC entry 1297 (class 1255 OID 420237)
-- Name: build_ride_geometry(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.build_ride_geometry(p_ride_id text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    point_count INTEGER;
    ride_geom geometry;
BEGIN
    SELECT COUNT(*) INTO point_count FROM ride_data WHERE ride_id = p_ride_id::uuid;
    IF point_count >= 2 THEN
      SELECT ST_SetSRID(
        ST_MakeLine(ST_MakePoint(longitude, latitude) ORDER BY timestamp),
        4326
      ) INTO ride_geom
      FROM ride_data WHERE ride_id = p_ride_id::uuid;

      UPDATE ride SET
        geom = ride_geom,
        geom_z10 = ST_Simplify(ride_geom, 0.0005),
        geom_z14 = ST_Simplify(ride_geom, 0.0001)
      WHERE id = p_ride_id::uuid;
    END IF;
END;
$$;


--
-- TOC entry 780 (class 1255 OID 70715)
-- Name: coordinates_to_linestring(jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.coordinates_to_linestring(coords_json jsonb) RETURNS public.geometry
    LANGUAGE plpgsql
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


--
-- TOC entry 486 (class 1255 OID 140880)
-- Name: get_all_trails_with_best_times(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_all_trails_with_best_times(lon float8, lat float8) RETURNS jsonb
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
      bt.best_time_ms
    FROM trails t
    LEFT JOIN (
      SELECT
        rat.trail_id,
        (EXTRACT(EPOCH FROM MIN(r.ended_at - r.started_at)) * 1000)::bigint as best_time_ms
      FROM rides_at_trails rat
      JOIN ride r ON rat.ride_id = r.id
      WHERE r.started_at IS NOT NULL
        AND r.ended_at IS NOT NULL
      GROUP BY rat.trail_id
    ) bt ON bt.trail_id = t.id
     WHERE t.geom IS NOT NULL
      AND ST_DWithin(
        t.geom::geography,
        ST_SetSRID(ST_MakePoint(lon, lat), 4326)::geography,
        50000
      )
    ORDER BY t.name
  ) trails_data;
$$;


--
-- TOC entry 807 (class 1255 OID 420231)
-- Name: get_friends_feed(text, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_friends_feed(input_user_id text, number_of_posts integer DEFAULT 100, post_offset integer DEFAULT 0) RETURNS json
    LANGUAGE sql STABLE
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
    JOIN follows AS f ON r.user_id = f.user_being_followed
                     AND f.follows_user = input_user_id::uuid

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
        rat.ride_id,
        json_agg(
          json_build_object(
            'id', t.id,
            'name', t.name,
            'description', t.description,
            'difficulty', t.average_difficulty,
            'style', t.style,
            'coordinates', t.coordinates
          )
        ) AS trails_array
      FROM rides_at_trails AS rat
      JOIN trails t ON rat.trail_id = t.id
      GROUP BY rat.ride_id
    ) AS rt ON r.id = rt.ride_id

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


--
-- TOC entry 1173 (class 1255 OID 420243)
-- Name: get_latest_posts(integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_latest_posts(number_of_posts integer DEFAULT 100, post_offset integer DEFAULT 0) RETURNS json
    LANGUAGE sql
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
      rat.ride_id,
      json_agg(
        json_build_object(
          'id', t.id,
          'name', t.name,
          'description', t.description,
          'difficulty', t.average_difficulty,
          'style', t.style,
          'coordinates', t.coordinates
        )
      ) AS trails_array
    FROM rides_at_trails AS rat
    JOIN trails t ON rat.trail_id = t.id
    GROUP BY rat.ride_id
  ) AS rt ON r.id = rt.ride_id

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


--
-- TOC entry 447 (class 1255 OID 420233)
-- Name: get_leaderboard_view_for_user(text, uuid, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_leaderboard_view_for_user(p_user_id text, p_trail_id uuid, max_limit integer DEFAULT 100) RETURNS json
    LANGUAGE sql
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
      (
        SELECT COALESCE(json_agg(row_to_json(rd)), '[]'::json)
        FROM ride_data AS rd
        WHERE rd.ride_id = br.ride_id
      ) AS ride_data,
      (
        SELECT json_agg(row_to_json(t))
        FROM trails AS t
        WHERE t.id = p_trail_id
      ) AS trails,
      row_to_json(u.*) AS ride_user,
      (
        SELECT COALESCE(json_agg(row_to_json(c)), '[]'::json)
        FROM comments AS c
        WHERE c.ride_id = br.ride_id
      ) AS comments,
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
      (
        SELECT COALESCE(json_agg(row_to_json(rd)), '[]'::json)
        FROM ride_data AS rd
        WHERE rd.ride_id = br.ride_id
      ) AS ride_data,
      (
        SELECT json_agg(row_to_json(t))
        FROM trails AS t
        WHERE t.id = p_trail_id
      ) AS trails,
      row_to_json(u.*) AS ride_user,
      (
        SELECT COALESCE(json_agg(row_to_json(c)), '[]'::json)
        FROM comments AS c
        WHERE c.ride_id = br.ride_id
      ) AS comments,
      (
        SELECT COUNT(*)::int
        FROM likes AS l
        WHERE l.ride_id = br.ride_id
      ) AS total_likes
    FROM best_rides AS br
    JOIN users AS u ON br.user_id = u.id
    WHERE br.user_id = p_user_id::uuid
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


--
-- TOC entry 818 (class 1255 OID 420244)
-- Name: get_my_latest_post(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_my_latest_post(user_id uuid) RETURNS json
    LANGUAGE sql
    AS $$
SELECT json_build_object(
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

WHERE r.user_id = get_my_latest_post.user_id
  AND r.is_public = true
ORDER BY r.created_at DESC
LIMIT 1;
$$;


--
-- TOC entry 1176 (class 1255 OID 420245)
-- Name: get_my_posts(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_my_posts(user_id uuid) RETURNS json
    LANGUAGE sql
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
    WHERE r.user_id = get_my_posts.user_id
      AND r.is_public = true
    ORDER BY r.created_at DESC
  ) AS posts;
$$;


--
-- TOC entry 1049 (class 1255 OID 420232)
-- Name: get_my_posts(text, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_my_posts(input_user_id text, number_of_posts integer DEFAULT 10, post_offset integer DEFAULT 0) RETURNS json
    LANGUAGE sql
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
        rat.ride_id,
        json_agg(
          json_build_object(
            'id', t.id,
            'name', t.name,
            'description', t.description,
            'difficulty', t.average_difficulty,
            'style', t.style,
            'coordinates', t.coordinates
          )
        ) AS trails_array
      FROM rides_at_trails AS rat
      JOIN trails t ON rat.trail_id = t.id
      GROUP BY rat.ride_id
    ) AS rt ON r.id = rt.ride_id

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

    WHERE r.user_id = input_user_id::uuid
      AND r.is_public = true
    ORDER BY r.created_at DESC
    LIMIT number_of_posts
    OFFSET post_offset
  ) sub;
$$;


--
-- TOC entry 1109 (class 1255 OID 977889)
-- Name: get_ridden_trails(public.geometry, numeric, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_ridden_trails(p_ride_geom public.geometry, p_min_coverage numeric DEFAULT 0.5, p_match_tolerance_meters integer DEFAULT 20) RETURNS TABLE(id uuid, name text, description text, style text, coordinates jsonb, created_at timestamp with time zone, created_by uuid, matched_length_m double precision, total_length_m double precision, coverage_ratio double precision)
    LANGUAGE sql
    AS $$
WITH params AS (
    SELECT
        ST_SetSRID(p_ride_geom, 4326) AS ride_geom_4326,
        ST_Buffer(
            ST_SetSRID(p_ride_geom, 4326)::geography,
            p_match_tolerance_meters
        )::geometry AS ride_buffer_geom
),
candidates AS (
    SELECT
        t.id,
        t.name,
        t.description,
        t.style,
        t.coordinates,
        t.created_at,
        t.created_by,
        t.geom,
        t.geom_geog,
        ST_Length(t.geom_geog) AS total_length_m
    FROM public.trails t
    CROSS JOIN params p
    WHERE p.ride_geom_4326 IS NOT NULL
      AND t.geom IS NOT NULL
      AND t.geom_geog IS NOT NULL
      AND ST_DWithin(
            t.geom_geog,
            p.ride_geom_4326::geography,
            p_match_tolerance_meters
      )
),
measured AS (
    SELECT
        c.id,
        c.name,
        c.description,
        c.style,
        c.coordinates,
        c.created_at,
        c.created_by,
        c.total_length_m,
        COALESCE(
            ST_Length(
                ST_Intersection(c.geom, p.ride_buffer_geom)::geography
            ),
            0
        ) AS matched_length_m
    FROM candidates c
    CROSS JOIN params p
)
SELECT
    m.id,
    m.name,
    m.description,
    m.style,
    m.coordinates,
    m.created_at,
    m.created_by,
    m.matched_length_m,
    m.total_length_m,
    CASE
        WHEN m.total_length_m > 0
            THEN m.matched_length_m / m.total_length_m
        ELSE 0
    END AS coverage_ratio
FROM measured m
WHERE CASE
        WHEN m.total_length_m > 0
            THEN m.matched_length_m / m.total_length_m
        ELSE 0
      END >= p_min_coverage
ORDER BY coverage_ratio DESC, m.name;
$$;


--
-- TOC entry 1220 (class 1255 OID 995847)
-- Name: get_ridden_trails_sampled(public.geometry, numeric, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_ridden_trails_sampled(p_ride_geom public.geometry, p_min_coverage numeric DEFAULT 0.5, p_match_tolerance_meters integer DEFAULT 20, p_sample_step_meters integer DEFAULT 10) RETURNS TABLE(id uuid, name text, description text, average_difficulty double precision, style text, coordinates jsonb, created_at timestamp with time zone, created_by uuid, matched_points integer, total_points integer, coverage_ratio double precision)
    LANGUAGE sql
    AS $$
WITH params AS (
    SELECT
        ST_SetSRID(p_ride_geom, 4326) AS ride_geom_4326
),
candidates AS (
    SELECT
        t.id,
        t.name,
        t.description,
        t.average_difficulty,
        t.style,
        t.coordinates,
        t.created_at,
        t.created_by,
        t.geom,
        ST_Length(t.geom::geography) AS trail_length_m
    FROM public.trails t
    CROSS JOIN params p
    WHERE p_ride_geom IS NOT NULL
      AND t.geom IS NOT NULL
      AND t.geom_geog IS NOT NULL
      AND ST_DWithin(
            t.geom_geog,
            p.ride_geom_4326::geography,
            p_match_tolerance_meters
      )
),
sample_points AS (
    SELECT
        tl.id,
        tl.name,
        tl.description,
        tl.average_difficulty,
        tl.style,
        tl.coordinates,
        tl.created_at,
        tl.created_by,
        tl.trail_length_m,
        gs.i,
        LEAST(
            1.0,
            (gs.i * p_sample_step_meters)::double precision / NULLIF(tl.trail_length_m, 0)
        ) AS frac,
        ST_LineInterpolatePoint(
            tl.geom,
            LEAST(
                1.0,
                (gs.i * p_sample_step_meters)::double precision / NULLIF(tl.trail_length_m, 0)
            )
        ) AS sample_geom
    FROM candidates tl
    CROSS JOIN LATERAL generate_series(
        0,
        GREATEST(1, CEIL(tl.trail_length_m / p_sample_step_meters::double precision)::integer)
    ) AS gs(i)
    WHERE tl.trail_length_m > 0
),
point_matches AS (
    SELECT
        sp.id,
        sp.name,
        sp.description,
        sp.average_difficulty,
        sp.style,
        sp.coordinates,
        sp.created_at,
        sp.created_by,
        COUNT(*)::integer AS total_points,
        COUNT(*) FILTER (
            WHERE ST_DWithin(
                sp.sample_geom::geography,
                p.ride_geom_4326::geography,
                p_match_tolerance_meters
            )
        )::integer AS matched_points
    FROM sample_points sp
    CROSS JOIN params p
    GROUP BY
        sp.id,
        sp.name,
        sp.description,
        sp.average_difficulty,
        sp.style,
        sp.coordinates,
        sp.created_at,
        sp.created_by
)
SELECT
    pm.id,
    pm.name,
    pm.description,
    pm.average_difficulty,
    pm.style,
    pm.coordinates,
    pm.created_at,
    pm.created_by,
    pm.matched_points,
    pm.total_points,
    CASE
        WHEN pm.total_points > 0
            THEN pm.matched_points::double precision / pm.total_points
        ELSE 0
    END AS coverage_ratio
FROM point_matches pm
WHERE CASE
        WHEN pm.total_points > 0
            THEN pm.matched_points::double precision / pm.total_points
        ELSE 0
      END >= p_min_coverage
ORDER BY coverage_ratio DESC, pm.name;
$$;


--
-- TOC entry 1246 (class 1255 OID 420239)
-- Name: get_rides_in_tile(integer, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_rides_in_tile(tile_z integer, tile_x integer, tile_y integer) RETURNS TABLE(id text, user_id text, title text, distance smallint, started_at timestamp with time zone, geom_wkt text)
    LANGUAGE plpgsql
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

  IF tile_z <= 11 THEN
    RETURN QUERY
    SELECT r.id::text, r.user_id::text, r.title, r.distance, r.started_at,
           ST_AsText(r.geom_z10) AS geom_wkt
    FROM ride r
    WHERE r.is_public = true
      AND r.geom_z10 IS NOT NULL
      AND ST_Intersects(r.geom_z10, bbox);
  ELSIF tile_z <= 14 THEN
    RETURN QUERY
    SELECT r.id::text, r.user_id::text, r.title, r.distance, r.started_at,
           ST_AsText(r.geom_z14) AS geom_wkt
    FROM ride r
    WHERE r.is_public = true
      AND r.geom_z14 IS NOT NULL
      AND ST_Intersects(r.geom_z14, bbox);
  ELSE
    RETURN QUERY
    SELECT r.id::text, r.user_id::text, r.title, r.distance, r.started_at,
           ST_AsText(r.geom) AS geom_wkt
    FROM ride r
    WHERE r.is_public = true
      AND r.geom IS NOT NULL
      AND ST_Intersects(r.geom, bbox);
  END IF;
END;
$$;


--
-- TOC entry 773 (class 1255 OID 420240)
-- Name: get_rides_within_distance(double precision, double precision, double precision); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_rides_within_distance(start_lat double precision, start_lng double precision, distance_meters double precision) RETURNS TABLE(id text, user_id text, title text, description text, location text, distance smallint, top_speed smallint, likes smallint, is_public boolean, started_at timestamp with time zone, ended_at timestamp with time zone, created_at timestamp with time zone, images text[], distance_from_point double precision, ride_data jsonb)
    LANGUAGE plpgsql
    AS $$
DECLARE
    search_point_geog geography;
BEGIN
    search_point_geog := ST_SetSRID(ST_MakePoint(start_lng, start_lat), 4326)::geography;

    RETURN QUERY
    SELECT
        r.id::text,
        r.user_id::text,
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
        ST_Distance(r.geom::geography, search_point_geog) AS distance_from_point,
        (
            SELECT jsonb_agg(rd)
            FROM ride_data rd
            WHERE rd.ride_id = r.id
              AND ST_DWithin(
                    search_point_geog,
                    ST_SetSRID(ST_MakePoint(rd.longitude, rd.latitude), 4326)::geography,
                    distance_meters
              )
        ) AS ride_data
    FROM ride r
    WHERE r.geom_geog IS NOT NULL
      -- Precise geographic distance filter and GiST index scan
      AND ST_DWithin(r.geom_geog, search_point_geog, distance_meters)
    ORDER BY distance_from_point ASC;
END;$$;


--
-- TOC entry 674 (class 1255 OID 995848)
-- Name: get_trail_at_point(double precision, double precision, double precision); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_trail_at_point(p_lat double precision, p_lng double precision, p_tolerance_meters double precision DEFAULT 50.0) RETURNS TABLE(id uuid, name text, description text, average_difficulty double precision, style text, coordinates jsonb, distance_meters double precision)
    LANGUAGE plpgsql STABLE
    AS $$
DECLARE
  search_point_geog geography;
BEGIN
  search_point_geog := ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography;

  RETURN QUERY
  SELECT *
  FROM (
    SELECT
      t.id, t.name, t.description, t.average_difficulty, t.style, t.coordinates,
      ST_Distance(t.geom_geog, search_point_geog) AS distance_meters
    FROM trails t
    WHERE t.geom_geog IS NOT NULL
      AND ST_DWithin(t.geom_geog, search_point_geog, p_tolerance_meters)
  ) q
  ORDER BY q.distance_meters
  LIMIT 1;
END;
$$;


--
-- TOC entry 1048 (class 1255 OID 420234)
-- Name: get_trail_leaderboard(uuid, integer, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_trail_leaderboard(trail_id uuid, max_limit integer, user_id text) RETURNS json
    LANGUAGE sql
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
      (
        SELECT COALESCE(json_agg(row_to_json(rd)), '[]'::json)
        FROM ride_data AS rd
        WHERE rd.ride_id = br.ride_id
      ) AS ride_data,
      (
        SELECT json_agg(row_to_json(t))
        FROM trails AS t
        WHERE t.id = get_trail_leaderboard.trail_id
      ) AS trails,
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
      (
        SELECT COALESCE(json_agg(row_to_json(c)), '[]'::json)
        FROM comments AS c
        WHERE c.ride_id = br.ride_id
      ) AS comments,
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
      (
        SELECT COALESCE(json_agg(row_to_json(rd)), '[]'::json)
        FROM ride_data AS rd
        WHERE rd.ride_id = br.ride_id
      ) AS ride_data,
      (
        SELECT json_agg(row_to_json(t))
        FROM trails AS t
        WHERE t.id = get_trail_leaderboard.trail_id
      ) AS trails,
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
      (
        SELECT COALESCE(json_agg(row_to_json(c)), '[]'::json)
        FROM comments AS c
        WHERE c.ride_id = br.ride_id
      ) AS comments,
      (
        SELECT COUNT(*)::int
        FROM likes AS l
        WHERE l.ride_id = br.ride_id
      ) AS total_likes
    FROM best_rides AS br
    JOIN users AS u ON br.user_id = u.id
    WHERE br.user_id = get_trail_leaderboard.user_id::uuid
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


--
-- TOC entry 423 (class 1255 OID 391743)
-- Name: get_trail_names_within_distance(double precision, double precision, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_trail_names_within_distance(p_lng double precision, p_lat double precision, p_limit integer DEFAULT 50) RETURNS jsonb
    LANGUAGE sql STABLE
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
      ORDER BY t.geom_geog <-> ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography                       
      LIMIT p_limit                                                                          
    ) trail
$$;


--
-- TOC entry 931 (class 1255 OID 995849)
-- Name: get_trails_in_bounds(double precision, double precision, double precision, double precision); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_trails_in_bounds(sw_lng double precision, sw_lat double precision, ne_lng double precision, ne_lat double precision) RETURNS TABLE(id uuid, name text, description text, average_difficulty double precision, style text, coordinates jsonb, created_at timestamp with time zone, created_by text)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT 
        t.id,
        t.name,
        t.description,
        t.average_difficulty,
        t.style,
        t.coordinates,
        t.created_at,
        t.created_by::text
    FROM trails t
    WHERE t.geom IS NOT NULL
      AND ST_Intersects(
            t.geom,
            ST_MakeEnvelope(sw_lng, sw_lat, ne_lng, ne_lat, 4326)
      );
END;
$$;


--
-- TOC entry 1182 (class 1255 OID 995851)
-- Name: get_trails_in_tile(integer, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_trails_in_tile(tile_z integer, tile_x integer, tile_y integer) RETURNS TABLE(id uuid, name text, style text, coordinates jsonb, geom_wkt text)
    LANGUAGE plpgsql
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

  IF tile_z <= 11 THEN
    RETURN QUERY
    SELECT t.id, t.name, t.style, t.coordinates,
           ST_AsText(t.geom_z10) AS geom_wkt
    FROM trails t
    WHERE t.geom_z10 IS NOT NULL
      AND ST_Intersects(t.geom_z10, bbox);
  ELSIF tile_z <= 14 THEN
    RETURN QUERY
    SELECT t.id, t.name, t.style, t.coordinates,
           ST_AsText(t.geom_z14) AS geom_wkt
    FROM trails t
    WHERE t.geom_z14 IS NOT NULL
      AND ST_Intersects(t.geom_z14, bbox);
  ELSE
    -- z15+: use full geometry; simplified geom_z14 has gaps too large
    -- for the small tile areas at close zoom (~150-300m per tile)
    RETURN QUERY
    SELECT t.id, t.name, t.style, t.coordinates,
           ST_AsText(t.geom) AS geom_wkt
    FROM trails t
    WHERE t.geom IS NOT NULL
      AND ST_Intersects(t.geom, bbox);
  END IF;
END;$$;


--
-- TOC entry 734 (class 1255 OID 420230)
-- Name: get_trails_ridden_by_user(text, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_trails_ridden_by_user(user_id text, number_of_trails_limit integer DEFAULT 100) RETURNS jsonb
    LANGUAGE sql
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
          AND r.user_id = get_trails_ridden_by_user.user_id::uuid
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
            AND r.user_id = get_trails_ridden_by_user.user_id::uuid
            AND r.started_at IS NOT NULL
            AND r.ended_at IS NOT NULL
        )
      )::integer as my_position
    FROM rides_at_trails rat
    JOIN ride r ON rat.ride_id = r.id
    JOIN trails t ON rat.trail_id = t.id
    WHERE r.user_id = get_trails_ridden_by_user.user_id::uuid
    ORDER BY t.id, t.name
    LIMIT number_of_trails_limit
  ) unique_trails;
$$;


--
-- TOC entry 743 (class 1255 OID 70972)
-- Name: get_trails_within_distance(double precision, double precision, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_trails_within_distance(start_lng double precision, start_lat double precision, distance_meters integer DEFAULT 10000) RETURNS TABLE(id uuid, name text, description text, difficulty text, style text, coordinates jsonb, created_at timestamp with time zone, created_by text, distance_from_start double precision)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT 
        t.id,
        t.name,
        t.description,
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


--
-- TOC entry 645 (class 1255 OID 420258)
-- Name: increment_trail_stats(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.increment_trail_stats(p_trail_id uuid, p_user_id uuid) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE public.trails
    SET 
        ride_count = ride_count + 1,
        ridden_by = CASE
            WHEN p_user_id = ANY(ridden_by) THEN ridden_by
            ELSE array_append(ridden_by, p_user_id)
        END
    WHERE id = p_trail_id;
END;
$$;


--
-- TOC entry 658 (class 1255 OID 420256)
-- Name: increment_trail_stats_fn(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.increment_trail_stats_fn() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_user_id uuid;
BEGIN
    -- Fetch the user_id associated with the new ride
    SELECT user_id INTO v_user_id
    FROM public.ride
    WHERE id = NEW.ride_id;

    -- Update the trail statistics
    IF v_user_id IS NOT NULL THEN
        UPDATE public.trails
        SET 
            ride_count = ride_count + 1,
            -- Add user_id to the array only if they are not already in it
            ridden_by = CASE
                WHEN v_user_id = ANY(ridden_by) THEN ridden_by
                ELSE array_append(ridden_by, v_user_id)
            END
        WHERE id = NEW.trail_id;
    END IF;

    RETURN NEW;
END;
$$;


--
-- TOC entry 534 (class 1255 OID 976753)
-- Name: recalculate_trail_review_averages(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.recalculate_trail_review_averages() RETURNS trigger
    LANGUAGE plpgsql
    AS $_$
DECLARE
  v_trail_id uuid;
BEGIN
  -- Handle INSERT / UPDATE / DELETE
  v_trail_id := COALESCE(NEW.trail_id, OLD.trail_id);

  UPDATE public.trails t
  SET
    average_rating = agg.average_rating,
    average_difficulty = agg.average_difficulty,
    average_flowiness = agg.average_flowiness,
    average_roughness = agg.average_roughness,
    average_speedyness = agg.average_speedyness,
    average_crowdiness = agg.average_crowdiness
  FROM (
    SELECT
      tr.trail_id,
      AVG(tr.rating::double precision) AS average_rating,
      AVG(
        CASE
          WHEN tr.difficulty ~ '^[0-9]+(\.[0-9]+)?$' THEN tr.difficulty::double precision
          ELSE NULL
        END
      ) AS average_difficulty,
      AVG(tr.flowiness::double precision) AS average_flowiness,
      AVG(tr.roughness::double precision) AS average_roughness,
      AVG(tr.speedyness::double precision) AS average_speedyness,
      AVG(tr.crowdiness::double precision) AS average_crowdiness
    FROM public.trail_reviews tr
    WHERE tr.trail_id = v_trail_id
    GROUP BY tr.trail_id
  ) AS agg
  WHERE t.id = agg.trail_id;

  -- If the last review was deleted, clear the averages
  UPDATE public.trails t
  SET
    average_rating = NULL,
    average_difficulty = NULL,
    average_flowiness = NULL,
    average_roughness = NULL,
    average_speedyness = NULL,
    average_crowdiness = NULL
  WHERE t.id = v_trail_id
    AND NOT EXISTS (
      SELECT 1
      FROM public.trail_reviews tr
      WHERE tr.trail_id = v_trail_id
    );

  RETURN COALESCE(NEW, OLD);
END;
$_$;


--
-- TOC entry 646 (class 1255 OID 420236)
-- Name: remove_like(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.remove_like(liked_by_user_id text, liked_post_ride_id text) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
    DELETE FROM likes
    WHERE likes.liked_by = liked_by_user_id::uuid
    AND likes.ride_id = liked_post_ride_id::uuid;

    UPDATE ride
    SET likes = likes - 1
    WHERE ride.id = liked_post_ride_id::uuid;
END;
$$;


--
-- TOC entry 831 (class 1255 OID 420238)
-- Name: search_users(text, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.search_users(q text, lim integer DEFAULT 10) RETURNS TABLE(id text, firstname text, lastname text)
    LANGUAGE sql STABLE
    AS $$
  SELECT id::text, firstname, lastname
  FROM users
  WHERE fullname ILIKE '%' || q || '%'
  ORDER BY similarity(fullname, q) DESC
  LIMIT lim;
$$;


--
-- TOC entry 543 (class 1255 OID 389908)
-- Name: sync_trail_geom_from_coordinates(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.sync_trail_geom_from_coordinates() RETURNS trigger
    LANGUAGE plpgsql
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


--
-- TOC entry 626 (class 1255 OID 979003)
-- Name: sync_trail_geometry(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.sync_trail_geometry() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  point_list text[];
  i integer;
  coord jsonb;
BEGIN
  -- Handle NULL or invalid coordinates by clearing geometry fields
  IF NEW.coordinates IS NULL
     OR jsonb_typeof(NEW.coordinates) != 'array'
     OR jsonb_array_length(NEW.coordinates) < 2 THEN
    NEW.geom := NULL;
    NEW.geom_z10 := NULL;
    NEW.geom_z14 := NULL;
    NEW.geom_geog := NULL;
    RETURN NEW;
  END IF;

  -- Build array of 'lng lat' strings
  FOR i IN 0..jsonb_array_length(NEW.coordinates)-1 LOOP
    coord := NEW.coordinates->i;

    -- Ensure coordinate is valid [lng, lat]
    IF jsonb_typeof(coord) = 'array' AND jsonb_array_length(coord) >= 2 THEN
      point_list := array_append(
        point_list,
        (coord->>0) || ' ' || (coord->>1)
      );
    END IF;
  END LOOP;

  -- Only create geometry if we have enough valid points
  IF array_length(point_list, 1) >= 2 THEN
    NEW.geom := ST_SetSRID(
      ST_GeomFromText('LINESTRING(' || array_to_string(point_list, ', ') || ')'),
      4326
    );

    NEW.geom_z10 := ST_Simplify(NEW.geom, 0.0005);
    NEW.geom_z14 := ST_Simplify(NEW.geom, 0.0001);
    NEW.geom_geog := NEW.geom::geography;
  ELSE
    NEW.geom := NULL;
    NEW.geom_z10 := NULL;
    NEW.geom_z14 := NULL;
    NEW.geom_geog := NULL;
  END IF;

  RETURN NEW;
END;
$$;


--
-- TOC entry 679 (class 1255 OID 399523)
-- Name: trigger_build_ride_geometry(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trigger_build_ride_geometry() RETURNS trigger
    LANGUAGE plpgsql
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
            geom_z14 = ST_Simplify(ride_geom, 0.0001),
            geom_geog = ride_geom::geography
        WHERE id = NEW.ride_id;
    END IF;
    
    RETURN NEW;
END;
$$;


--
-- TOC entry 1100 (class 1255 OID 966682)
-- Name: update_trail_geom_geog(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_trail_geom_geog() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  NEW.geom_geog = NEW.geom::geography;
  RETURN NEW;
END;
$$;


--
-- TOC entry 1208 (class 1255 OID 979043)
-- Name: update_user_ride_counts(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_user_ride_counts() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    IF (TG_OP = 'INSERT') THEN
        UPDATE public.users
        SET total_rides = total_rides + 1,
            yearly_rides = yearly_rides + (CASE WHEN EXTRACT(YEAR FROM NEW.started_at) = EXTRACT(YEAR FROM NOW()) THEN 1 ELSE 0 END)
        WHERE id = NEW.user_id;
    ELSIF (TG_OP = 'DELETE') THEN
        UPDATE public.users
        SET total_rides = GREATEST(0, total_rides - 1),
            yearly_rides = GREATEST(0, yearly_rides - (CASE WHEN EXTRACT(YEAR FROM OLD.started_at) = EXTRACT(YEAR FROM NOW()) THEN 1 ELSE 0 END))
        WHERE id = OLD.user_id;
    END IF;
    RETURN NULL;
END;
$$;


--
-- TOC entry 938 (class 1255 OID 17219)
-- Name: apply_rls(jsonb, integer); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.apply_rls(wal jsonb, max_record_bytes integer DEFAULT (1024 * 1024)) RETURNS SETOF realtime.wal_rls
    LANGUAGE plpgsql
    AS $$
declare
-- Regclass of the table e.g. public.notes
entity_ regclass = (quote_ident(wal ->> 'schema') || '.' || quote_ident(wal ->> 'table'))::regclass;

-- I, U, D, T: insert, update ...
action realtime.action = (
    case wal ->> 'action'
        when 'I' then 'INSERT'
        when 'U' then 'UPDATE'
        when 'D' then 'DELETE'
        else 'ERROR'
    end
);

-- Is row level security enabled for the table
is_rls_enabled bool = relrowsecurity from pg_class where oid = entity_;

subscriptions realtime.subscription[] = array_agg(subs)
    from
        realtime.subscription subs
    where
        subs.entity = entity_
        -- Filter by action early - only get subscriptions interested in this action
        -- action_filter column can be: '*' (all), 'INSERT', 'UPDATE', or 'DELETE'
        and (subs.action_filter = '*' or subs.action_filter = action::text);

-- Subscription vars
roles regrole[] = array_agg(distinct us.claims_role::text)
    from
        unnest(subscriptions) us;

working_role regrole;
claimed_role regrole;
claims jsonb;

subscription_id uuid;
subscription_has_access bool;
visible_to_subscription_ids uuid[] = '{}';

-- structured info for wal's columns
columns realtime.wal_column[];
-- previous identity values for update/delete
old_columns realtime.wal_column[];

error_record_exceeds_max_size boolean = octet_length(wal::text) > max_record_bytes;

-- Primary jsonb output for record
output jsonb;

begin
perform set_config('role', null, true);

columns =
    array_agg(
        (
            x->>'name',
            x->>'type',
            x->>'typeoid',
            realtime.cast(
                (x->'value') #>> '{}',
                coalesce(
                    (x->>'typeoid')::regtype, -- null when wal2json version <= 2.4
                    (x->>'type')::regtype
                )
            ),
            (pks ->> 'name') is not null,
            true
        )::realtime.wal_column
    )
    from
        jsonb_array_elements(wal -> 'columns') x
        left join jsonb_array_elements(wal -> 'pk') pks
            on (x ->> 'name') = (pks ->> 'name');

old_columns =
    array_agg(
        (
            x->>'name',
            x->>'type',
            x->>'typeoid',
            realtime.cast(
                (x->'value') #>> '{}',
                coalesce(
                    (x->>'typeoid')::regtype, -- null when wal2json version <= 2.4
                    (x->>'type')::regtype
                )
            ),
            (pks ->> 'name') is not null,
            true
        )::realtime.wal_column
    )
    from
        jsonb_array_elements(wal -> 'identity') x
        left join jsonb_array_elements(wal -> 'pk') pks
            on (x ->> 'name') = (pks ->> 'name');

for working_role in select * from unnest(roles) loop

    -- Update `is_selectable` for columns and old_columns
    columns =
        array_agg(
            (
                c.name,
                c.type_name,
                c.type_oid,
                c.value,
                c.is_pkey,
                pg_catalog.has_column_privilege(working_role, entity_, c.name, 'SELECT')
            )::realtime.wal_column
        )
        from
            unnest(columns) c;

    old_columns =
            array_agg(
                (
                    c.name,
                    c.type_name,
                    c.type_oid,
                    c.value,
                    c.is_pkey,
                    pg_catalog.has_column_privilege(working_role, entity_, c.name, 'SELECT')
                )::realtime.wal_column
            )
            from
                unnest(old_columns) c;

    if action <> 'DELETE' and count(1) = 0 from unnest(columns) c where c.is_pkey then
        return next (
            jsonb_build_object(
                'schema', wal ->> 'schema',
                'table', wal ->> 'table',
                'type', action
            ),
            is_rls_enabled,
            -- subscriptions is already filtered by entity
            (select array_agg(s.subscription_id) from unnest(subscriptions) as s where claims_role = working_role),
            array['Error 400: Bad Request, no primary key']
        )::realtime.wal_rls;

    -- The claims role does not have SELECT permission to the primary key of entity
    elsif action <> 'DELETE' and sum(c.is_selectable::int) <> count(1) from unnest(columns) c where c.is_pkey then
        return next (
            jsonb_build_object(
                'schema', wal ->> 'schema',
                'table', wal ->> 'table',
                'type', action
            ),
            is_rls_enabled,
            (select array_agg(s.subscription_id) from unnest(subscriptions) as s where claims_role = working_role),
            array['Error 401: Unauthorized']
        )::realtime.wal_rls;

    else
        output = jsonb_build_object(
            'schema', wal ->> 'schema',
            'table', wal ->> 'table',
            'type', action,
            'commit_timestamp', to_char(
                ((wal ->> 'timestamp')::timestamptz at time zone 'utc'),
                'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'
            ),
            'columns', (
                select
                    jsonb_agg(
                        jsonb_build_object(
                            'name', pa.attname,
                            'type', pt.typname
                        )
                        order by pa.attnum asc
                    )
                from
                    pg_attribute pa
                    join pg_type pt
                        on pa.atttypid = pt.oid
                where
                    attrelid = entity_
                    and attnum > 0
                    and pg_catalog.has_column_privilege(working_role, entity_, pa.attname, 'SELECT')
            )
        )
        -- Add "record" key for insert and update
        || case
            when action in ('INSERT', 'UPDATE') then
                jsonb_build_object(
                    'record',
                    (
                        select
                            jsonb_object_agg(
                                -- if unchanged toast, get column name and value from old record
                                coalesce((c).name, (oc).name),
                                case
                                    when (c).name is null then (oc).value
                                    else (c).value
                                end
                            )
                        from
                            unnest(columns) c
                            full outer join unnest(old_columns) oc
                                on (c).name = (oc).name
                        where
                            coalesce((c).is_selectable, (oc).is_selectable)
                            and ( not error_record_exceeds_max_size or (octet_length((c).value::text) <= 64))
                    )
                )
            else '{}'::jsonb
        end
        -- Add "old_record" key for update and delete
        || case
            when action = 'UPDATE' then
                jsonb_build_object(
                        'old_record',
                        (
                            select jsonb_object_agg((c).name, (c).value)
                            from unnest(old_columns) c
                            where
                                (c).is_selectable
                                and ( not error_record_exceeds_max_size or (octet_length((c).value::text) <= 64))
                        )
                    )
            when action = 'DELETE' then
                jsonb_build_object(
                    'old_record',
                    (
                        select jsonb_object_agg((c).name, (c).value)
                        from unnest(old_columns) c
                        where
                            (c).is_selectable
                            and ( not error_record_exceeds_max_size or (octet_length((c).value::text) <= 64))
                            and ( not is_rls_enabled or (c).is_pkey ) -- if RLS enabled, we can't secure deletes so filter to pkey
                    )
                )
            else '{}'::jsonb
        end;

        -- Create the prepared statement
        if is_rls_enabled and action <> 'DELETE' then
            if (select 1 from pg_prepared_statements where name = 'walrus_rls_stmt' limit 1) > 0 then
                deallocate walrus_rls_stmt;
            end if;
            execute realtime.build_prepared_statement_sql('walrus_rls_stmt', entity_, columns);
        end if;

        visible_to_subscription_ids = '{}';

        for subscription_id, claims in (
                select
                    subs.subscription_id,
                    subs.claims
                from
                    unnest(subscriptions) subs
                where
                    subs.entity = entity_
                    and subs.claims_role = working_role
                    and (
                        realtime.is_visible_through_filters(columns, subs.filters)
                        or (
                          action = 'DELETE'
                          and realtime.is_visible_through_filters(old_columns, subs.filters)
                        )
                    )
        ) loop

            if not is_rls_enabled or action = 'DELETE' then
                visible_to_subscription_ids = visible_to_subscription_ids || subscription_id;
            else
                -- Check if RLS allows the role to see the record
                perform
                    -- Trim leading and trailing quotes from working_role because set_config
                    -- doesn't recognize the role as valid if they are included
                    set_config('role', trim(both '"' from working_role::text), true),
                    set_config('request.jwt.claims', claims::text, true);

                execute 'execute walrus_rls_stmt' into subscription_has_access;

                if subscription_has_access then
                    visible_to_subscription_ids = visible_to_subscription_ids || subscription_id;
                end if;
            end if;
        end loop;

        perform set_config('role', null, true);

        return next (
            output,
            is_rls_enabled,
            visible_to_subscription_ids,
            case
                when error_record_exceeds_max_size then array['Error 413: Payload Too Large']
                else '{}'
            end
        )::realtime.wal_rls;

    end if;
end loop;

perform set_config('role', null, true);
end;
$$;


--
-- TOC entry 990 (class 1255 OID 17221)
-- Name: broadcast_changes(text, text, text, text, text, record, record, text); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.broadcast_changes(topic_name text, event_name text, operation text, table_name text, table_schema text, new record, old record, level text DEFAULT 'ROW'::text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    -- Declare a variable to hold the JSONB representation of the row
    row_data jsonb := '{}'::jsonb;
BEGIN
    IF level = 'STATEMENT' THEN
        RAISE EXCEPTION 'function can only be triggered for each row, not for each statement';
    END IF;
    -- Check the operation type and handle accordingly
    IF operation = 'INSERT' OR operation = 'UPDATE' OR operation = 'DELETE' THEN
        row_data := jsonb_build_object('old_record', OLD, 'record', NEW, 'operation', operation, 'table', table_name, 'schema', table_schema);
        PERFORM realtime.send (row_data, event_name, topic_name);
    ELSE
        RAISE EXCEPTION 'Unexpected operation type: %', operation;
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Failed to process the row: %', SQLERRM;
END;

$$;


--
-- TOC entry 1101 (class 1255 OID 17222)
-- Name: build_prepared_statement_sql(text, regclass, realtime.wal_column[]); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.build_prepared_statement_sql(prepared_statement_name text, entity regclass, columns realtime.wal_column[]) RETURNS text
    LANGUAGE sql
    AS $$
      /*
      Builds a sql string that, if executed, creates a prepared statement to
      tests retrive a row from *entity* by its primary key columns.
      Example
          select realtime.build_prepared_statement_sql('public.notes', '{"id"}'::text[], '{"bigint"}'::text[])
      */
          select
      'prepare ' || prepared_statement_name || ' as
          select
              exists(
                  select
                      1
                  from
                      ' || entity || '
                  where
                      ' || string_agg(quote_ident(pkc.name) || '=' || quote_nullable(pkc.value #>> '{}') , ' and ') || '
              )'
          from
              unnest(columns) pkc
          where
              pkc.is_pkey
          group by
              entity
      $$;


--
-- TOC entry 939 (class 1255 OID 17223)
-- Name: cast(text, regtype); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime."cast"(val text, type_ regtype) RETURNS jsonb
    LANGUAGE plpgsql IMMUTABLE
    AS $$
declare
  res jsonb;
begin
  if type_::text = 'bytea' then
    return to_jsonb(val);
  end if;
  execute format('select to_jsonb(%L::'|| type_::text || ')', val) into res;
  return res;
end
$$;


--
-- TOC entry 1213 (class 1255 OID 17224)
-- Name: check_equality_op(realtime.equality_op, regtype, text, text); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.check_equality_op(op realtime.equality_op, type_ regtype, val_1 text, val_2 text) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    AS $$
      /*
      Casts *val_1* and *val_2* as type *type_* and check the *op* condition for truthiness
      */
      declare
          op_symbol text = (
              case
                  when op = 'eq' then '='
                  when op = 'neq' then '!='
                  when op = 'lt' then '<'
                  when op = 'lte' then '<='
                  when op = 'gt' then '>'
                  when op = 'gte' then '>='
                  when op = 'in' then '= any'
                  else 'UNKNOWN OP'
              end
          );
          res boolean;
      begin
          execute format(
              'select %L::'|| type_::text || ' ' || op_symbol
              || ' ( %L::'
              || (
                  case
                      when op = 'in' then type_::text || '[]'
                      else type_::text end
              )
              || ')', val_1, val_2) into res;
          return res;
      end;
      $$;


--
-- TOC entry 625 (class 1255 OID 17225)
-- Name: is_visible_through_filters(realtime.wal_column[], realtime.user_defined_filter[]); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.is_visible_through_filters(columns realtime.wal_column[], filters realtime.user_defined_filter[]) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    AS $_$
    /*
    Should the record be visible (true) or filtered out (false) after *filters* are applied
    */
        select
            -- Default to allowed when no filters present
            $2 is null -- no filters. this should not happen because subscriptions has a default
            or array_length($2, 1) is null -- array length of an empty array is null
            or bool_and(
                coalesce(
                    realtime.check_equality_op(
                        op:=f.op,
                        type_:=coalesce(
                            col.type_oid::regtype, -- null when wal2json version <= 2.4
                            col.type_name::regtype
                        ),
                        -- cast jsonb to text
                        val_1:=col.value #>> '{}',
                        val_2:=f.value
                    ),
                    false -- if null, filter does not match
                )
            )
        from
            unnest(filters) f
            join unnest(columns) col
                on f.column_name = col.name;
    $_$;


--
-- TOC entry 671 (class 1255 OID 995846)
-- Name: list_changes(name, name, integer, integer); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.list_changes(publication name, slot_name name, max_changes integer, max_record_bytes integer) RETURNS TABLE(wal jsonb, is_rls_enabled boolean, subscription_ids uuid[], errors text[], slot_changes_count bigint)
    LANGUAGE sql
    SET log_min_messages TO 'fatal'
    AS $$
  WITH pub AS (
    SELECT
      concat_ws(
        ',',
        CASE WHEN bool_or(pubinsert) THEN 'insert' ELSE NULL END,
        CASE WHEN bool_or(pubupdate) THEN 'update' ELSE NULL END,
        CASE WHEN bool_or(pubdelete) THEN 'delete' ELSE NULL END
      ) AS w2j_actions,
      coalesce(
        string_agg(
          realtime.quote_wal2json(format('%I.%I', schemaname, tablename)::regclass),
          ','
        ) filter (WHERE ppt.tablename IS NOT NULL AND ppt.tablename NOT LIKE '% %'),
        ''
      ) AS w2j_add_tables
    FROM pg_publication pp
    LEFT JOIN pg_publication_tables ppt ON pp.pubname = ppt.pubname
    WHERE pp.pubname = publication
    GROUP BY pp.pubname
    LIMIT 1
  ),
  -- MATERIALIZED ensures pg_logical_slot_get_changes is called exactly once
  w2j AS MATERIALIZED (
    SELECT x.*, pub.w2j_add_tables
    FROM pub,
         pg_logical_slot_get_changes(
           slot_name, null, max_changes,
           'include-pk', 'true',
           'include-transaction', 'false',
           'include-timestamp', 'true',
           'include-type-oids', 'true',
           'format-version', '2',
           'actions', pub.w2j_actions,
           'add-tables', pub.w2j_add_tables
         ) x
  ),
  -- Count raw slot entries before apply_rls/subscription filter
  slot_count AS (
    SELECT count(*)::bigint AS cnt
    FROM w2j
    WHERE w2j.w2j_add_tables <> ''
  ),
  -- Apply RLS and filter as before
  rls_filtered AS (
    SELECT xyz.wal, xyz.is_rls_enabled, xyz.subscription_ids, xyz.errors
    FROM w2j,
         realtime.apply_rls(
           wal := w2j.data::jsonb,
           max_record_bytes := max_record_bytes
         ) xyz(wal, is_rls_enabled, subscription_ids, errors)
    WHERE w2j.w2j_add_tables <> ''
      AND xyz.subscription_ids[1] IS NOT NULL
  )
  -- Real rows with slot count attached
  SELECT rf.wal, rf.is_rls_enabled, rf.subscription_ids, rf.errors, sc.cnt
  FROM rls_filtered rf, slot_count sc

  UNION ALL

  -- Sentinel row: always returned when no real rows exist so Elixir can
  -- always read slot_changes_count. Identified by wal IS NULL.
  SELECT null, null, null, null, sc.cnt
  FROM slot_count sc
  WHERE NOT EXISTS (SELECT 1 FROM rls_filtered)
$$;


--
-- TOC entry 588 (class 1255 OID 17227)
-- Name: quote_wal2json(regclass); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.quote_wal2json(entity regclass) RETURNS text
    LANGUAGE sql IMMUTABLE STRICT
    AS $$
      select
        (
          select string_agg('' || ch,'')
          from unnest(string_to_array(nsp.nspname::text, null)) with ordinality x(ch, idx)
          where
            not (x.idx = 1 and x.ch = '"')
            and not (
              x.idx = array_length(string_to_array(nsp.nspname::text, null), 1)
              and x.ch = '"'
            )
        )
        || '.'
        || (
          select string_agg('' || ch,'')
          from unnest(string_to_array(pc.relname::text, null)) with ordinality x(ch, idx)
          where
            not (x.idx = 1 and x.ch = '"')
            and not (
              x.idx = array_length(string_to_array(nsp.nspname::text, null), 1)
              and x.ch = '"'
            )
          )
      from
        pg_class pc
        join pg_namespace nsp
          on pc.relnamespace = nsp.oid
      where
        pc.oid = entity
    $$;


--
-- TOC entry 982 (class 1255 OID 17228)
-- Name: send(jsonb, text, text, boolean); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.send(payload jsonb, event text, topic text, private boolean DEFAULT true) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  generated_id uuid;
  final_payload jsonb;
BEGIN
  BEGIN
    -- Generate a new UUID for the id
    generated_id := gen_random_uuid();

    -- Check if payload has an 'id' key, if not, add the generated UUID
    IF payload ? 'id' THEN
      final_payload := payload;
    ELSE
      final_payload := jsonb_set(payload, '{id}', to_jsonb(generated_id));
    END IF;

    -- Set the topic configuration
    EXECUTE format('SET LOCAL realtime.topic TO %L', topic);

    -- Attempt to insert the message
    INSERT INTO realtime.messages (id, payload, event, topic, private, extension)
    VALUES (generated_id, final_payload, event, topic, private, 'broadcast');
  EXCEPTION
    WHEN OTHERS THEN
      -- Capture and notify the error
      RAISE WARNING 'ErrorSendingBroadcastMessage: %', SQLERRM;
  END;
END;
$$;


--
-- TOC entry 1034 (class 1255 OID 17229)
-- Name: subscription_check_filters(); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.subscription_check_filters() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
    /*
    Validates that the user defined filters for a subscription:
    - refer to valid columns that the claimed role may access
    - values are coercable to the correct column type
    */
    declare
        col_names text[] = coalesce(
                array_agg(c.column_name order by c.ordinal_position),
                '{}'::text[]
            )
            from
                information_schema.columns c
            where
                format('%I.%I', c.table_schema, c.table_name)::regclass = new.entity
                and pg_catalog.has_column_privilege(
                    (new.claims ->> 'role'),
                    format('%I.%I', c.table_schema, c.table_name)::regclass,
                    c.column_name,
                    'SELECT'
                );
        filter realtime.user_defined_filter;
        col_type regtype;

        in_val jsonb;
    begin
        for filter in select * from unnest(new.filters) loop
            -- Filtered column is valid
            if not filter.column_name = any(col_names) then
                raise exception 'invalid column for filter %', filter.column_name;
            end if;

            -- Type is sanitized and safe for string interpolation
            col_type = (
                select atttypid::regtype
                from pg_catalog.pg_attribute
                where attrelid = new.entity
                      and attname = filter.column_name
            );
            if col_type is null then
                raise exception 'failed to lookup type for column %', filter.column_name;
            end if;

            -- Set maximum number of entries for in filter
            if filter.op = 'in'::realtime.equality_op then
                in_val = realtime.cast(filter.value, (col_type::text || '[]')::regtype);
                if coalesce(jsonb_array_length(in_val), 0) > 100 then
                    raise exception 'too many values for `in` filter. Maximum 100';
                end if;
            else
                -- raises an exception if value is not coercable to type
                perform realtime.cast(filter.value, col_type);
            end if;

        end loop;

        -- Apply consistent order to filters so the unique constraint on
        -- (subscription_id, entity, filters) can't be tricked by a different filter order
        new.filters = coalesce(
            array_agg(f order by f.column_name, f.op, f.value),
            '{}'
        ) from unnest(new.filters) f;

        return new;
    end;
    $$;


--
-- TOC entry 507 (class 1255 OID 17230)
-- Name: to_regrole(text); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.to_regrole(role_name text) RETURNS regrole
    LANGUAGE sql IMMUTABLE
    AS $$ select role_name::regrole $$;


--
-- TOC entry 801 (class 1255 OID 17231)
-- Name: topic(); Type: FUNCTION; Schema: realtime; Owner: -
--

CREATE FUNCTION realtime.topic() RETURNS text
    LANGUAGE sql STABLE
    AS $$
select nullif(current_setting('realtime.topic', true), '')::text;
$$;


--
-- TOC entry 506 (class 1255 OID 994718)
-- Name: allow_any_operation(text[]); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.allow_any_operation(expected_operations text[]) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
  WITH current_operation AS (
    SELECT storage.operation() AS raw_operation
  ),
  normalized AS (
    SELECT CASE
      WHEN raw_operation LIKE 'storage.%' THEN substr(raw_operation, 9)
      ELSE raw_operation
    END AS current_operation
    FROM current_operation
  )
  SELECT EXISTS (
    SELECT 1
    FROM normalized n
    CROSS JOIN LATERAL unnest(expected_operations) AS expected_operation
    WHERE expected_operation IS NOT NULL
      AND expected_operation <> ''
      AND n.current_operation = CASE
        WHEN expected_operation LIKE 'storage.%' THEN substr(expected_operation, 9)
        ELSE expected_operation
      END
  );
$$;


--
-- TOC entry 1224 (class 1255 OID 994717)
-- Name: allow_only_operation(text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.allow_only_operation(expected_operation text) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
  WITH current_operation AS (
    SELECT storage.operation() AS raw_operation
  ),
  normalized AS (
    SELECT
      CASE
        WHEN raw_operation LIKE 'storage.%' THEN substr(raw_operation, 9)
        ELSE raw_operation
      END AS current_operation,
      CASE
        WHEN expected_operation LIKE 'storage.%' THEN substr(expected_operation, 9)
        ELSE expected_operation
      END AS requested_operation
    FROM current_operation
  )
  SELECT CASE
    WHEN requested_operation IS NULL OR requested_operation = '' THEN FALSE
    ELSE COALESCE(current_operation = requested_operation, FALSE)
  END
  FROM normalized;
$$;


--
-- TOC entry 1300 (class 1255 OID 17232)
-- Name: can_insert_object(text, text, uuid, jsonb); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.can_insert_object(bucketid text, name text, owner uuid, metadata jsonb) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO "storage"."objects" ("bucket_id", "name", "owner", "metadata") VALUES (bucketid, name, owner, metadata);
  -- hack to rollback the successful insert
  RAISE sqlstate 'PT200' using
  message = 'ROLLBACK',
  detail = 'rollback successful insert';
END
$$;


--
-- TOC entry 963 (class 1255 OID 102271)
-- Name: delete_leaf_prefixes(text[], text[]); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.delete_leaf_prefixes(bucket_ids text[], names text[]) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_rows_deleted integer;
BEGIN
    LOOP
        WITH candidates AS (
            SELECT DISTINCT
                t.bucket_id,
                unnest(storage.get_prefixes(t.name)) AS name
            FROM unnest(bucket_ids, names) AS t(bucket_id, name)
        ),
        uniq AS (
             SELECT
                 bucket_id,
                 name,
                 storage.get_level(name) AS level
             FROM candidates
             WHERE name <> ''
             GROUP BY bucket_id, name
        ),
        leaf AS (
             SELECT
                 p.bucket_id,
                 p.name,
                 p.level
             FROM storage.prefixes AS p
                  JOIN uniq AS u
                       ON u.bucket_id = p.bucket_id
                           AND u.name = p.name
                           AND u.level = p.level
             WHERE NOT EXISTS (
                 SELECT 1
                 FROM storage.objects AS o
                 WHERE o.bucket_id = p.bucket_id
                   AND o.level = p.level + 1
                   AND o.name COLLATE "C" LIKE p.name || '/%'
             )
             AND NOT EXISTS (
                 SELECT 1
                 FROM storage.prefixes AS c
                 WHERE c.bucket_id = p.bucket_id
                   AND c.level = p.level + 1
                   AND c.name COLLATE "C" LIKE p.name || '/%'
             )
        )
        DELETE
        FROM storage.prefixes AS p
            USING leaf AS l
        WHERE p.bucket_id = l.bucket_id
          AND p.name = l.name
          AND p.level = l.level;

        GET DIAGNOSTICS v_rows_deleted = ROW_COUNT;
        EXIT WHEN v_rows_deleted = 0;
    END LOOP;
END;
$$;


--
-- TOC entry 999 (class 1255 OID 62335)
-- Name: enforce_bucket_name_length(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.enforce_bucket_name_length() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
begin
    if length(new.name) > 100 then
        raise exception 'bucket name "%" is too long (% characters). Max is 100.', new.name, length(new.name);
    end if;
    return new;
end;
$$;


--
-- TOC entry 703 (class 1255 OID 17233)
-- Name: extension(text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.extension(name text) RETURNS text
    LANGUAGE plpgsql IMMUTABLE
    AS $$
DECLARE
    _parts text[];
    _filename text;
BEGIN
    SELECT string_to_array(name, '/') INTO _parts;
    SELECT _parts[array_length(_parts,1)] INTO _filename;
    RETURN reverse(split_part(reverse(_filename), '.', 1));
END
$$;


--
-- TOC entry 1168 (class 1255 OID 17234)
-- Name: filename(text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.filename(name text) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
_parts text[];
BEGIN
	select string_to_array(name, '/') into _parts;
	return _parts[array_length(_parts,1)];
END
$$;


--
-- TOC entry 994 (class 1255 OID 17235)
-- Name: foldername(text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.foldername(name text) RETURNS text[]
    LANGUAGE plpgsql IMMUTABLE
    AS $$
DECLARE
    _parts text[];
BEGIN
    -- Split on "/" to get path segments
    SELECT string_to_array(name, '/') INTO _parts;
    -- Return everything except the last segment
    RETURN _parts[1 : array_length(_parts,1) - 1];
END
$$;


--
-- TOC entry 1320 (class 1255 OID 402846)
-- Name: get_common_prefix(text, text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.get_common_prefix(p_key text, p_prefix text, p_delimiter text) RETURNS text
    LANGUAGE sql IMMUTABLE
    AS $$
SELECT CASE
    WHEN position(p_delimiter IN substring(p_key FROM length(p_prefix) + 1)) > 0
    THEN left(p_key, length(p_prefix) + position(p_delimiter IN substring(p_key FROM length(p_prefix) + 1)))
    ELSE NULL
END;
$$;


--
-- TOC entry 1242 (class 1255 OID 62298)
-- Name: get_level(text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.get_level(name text) RETURNS integer
    LANGUAGE sql IMMUTABLE STRICT
    AS $$
SELECT array_length(string_to_array("name", '/'), 1);
$$;


--
-- TOC entry 1172 (class 1255 OID 62314)
-- Name: get_prefix(text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.get_prefix(name text) RETURNS text
    LANGUAGE sql IMMUTABLE STRICT
    AS $_$
SELECT
    CASE WHEN strpos("name", '/') > 0 THEN
             regexp_replace("name", '[\/]{1}[^\/]+\/?$', '')
         ELSE
             ''
        END;
$_$;


--
-- TOC entry 477 (class 1255 OID 62315)
-- Name: get_prefixes(text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.get_prefixes(name text) RETURNS text[]
    LANGUAGE plpgsql IMMUTABLE STRICT
    AS $$
DECLARE
    parts text[];
    prefixes text[];
    prefix text;
BEGIN
    -- Split the name into parts by '/'
    parts := string_to_array("name", '/');
    prefixes := '{}';

    -- Construct the prefixes, stopping one level below the last part
    FOR i IN 1..array_length(parts, 1) - 1 LOOP
            prefix := array_to_string(parts[1:i], '/');
            prefixes := array_append(prefixes, prefix);
    END LOOP;

    RETURN prefixes;
END;
$$;


--
-- TOC entry 819 (class 1255 OID 62333)
-- Name: get_size_by_bucket(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.get_size_by_bucket() RETURNS TABLE(size bigint, bucket_id text)
    LANGUAGE plpgsql STABLE
    AS $$
BEGIN
    return query
        select sum((metadata->>'size')::bigint) as size, obj.bucket_id
        from "storage".objects as obj
        group by obj.bucket_id;
END
$$;


--
-- TOC entry 920 (class 1255 OID 17237)
-- Name: list_multipart_uploads_with_delimiter(text, text, text, integer, text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.list_multipart_uploads_with_delimiter(bucket_id text, prefix_param text, delimiter_param text, max_keys integer DEFAULT 100, next_key_token text DEFAULT ''::text, next_upload_token text DEFAULT ''::text) RETURNS TABLE(key text, id text, created_at timestamp with time zone)
    LANGUAGE plpgsql
    AS $_$
BEGIN
    RETURN QUERY EXECUTE
        'SELECT DISTINCT ON(key COLLATE "C") * from (
            SELECT
                CASE
                    WHEN position($2 IN substring(key from length($1) + 1)) > 0 THEN
                        substring(key from 1 for length($1) + position($2 IN substring(key from length($1) + 1)))
                    ELSE
                        key
                END AS key, id, created_at
            FROM
                storage.s3_multipart_uploads
            WHERE
                bucket_id = $5 AND
                key ILIKE $1 || ''%'' AND
                CASE
                    WHEN $4 != '''' AND $6 = '''' THEN
                        CASE
                            WHEN position($2 IN substring(key from length($1) + 1)) > 0 THEN
                                substring(key from 1 for length($1) + position($2 IN substring(key from length($1) + 1))) COLLATE "C" > $4
                            ELSE
                                key COLLATE "C" > $4
                            END
                    ELSE
                        true
                END AND
                CASE
                    WHEN $6 != '''' THEN
                        id COLLATE "C" > $6
                    ELSE
                        true
                    END
            ORDER BY
                key COLLATE "C" ASC, created_at ASC) as e order by key COLLATE "C" LIMIT $3'
        USING prefix_param, delimiter_param, max_keys, next_key_token, bucket_id, next_upload_token;
END;
$_$;


--
-- TOC entry 444 (class 1255 OID 402847)
-- Name: list_objects_with_delimiter(text, text, text, integer, text, text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.list_objects_with_delimiter(_bucket_id text, prefix_param text, delimiter_param text, max_keys integer DEFAULT 100, start_after text DEFAULT ''::text, next_token text DEFAULT ''::text, sort_order text DEFAULT 'asc'::text) RETURNS TABLE(name text, id uuid, metadata jsonb, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone)
    LANGUAGE plpgsql STABLE
    AS $_$
DECLARE
    v_peek_name TEXT;
    v_current RECORD;
    v_common_prefix TEXT;

    -- Configuration
    v_is_asc BOOLEAN;
    v_prefix TEXT;
    v_start TEXT;
    v_upper_bound TEXT;
    v_file_batch_size INT;

    -- Seek state
    v_next_seek TEXT;
    v_count INT := 0;

    -- Dynamic SQL for batch query only
    v_batch_query TEXT;

BEGIN
    -- ========================================================================
    -- INITIALIZATION
    -- ========================================================================
    v_is_asc := lower(coalesce(sort_order, 'asc')) = 'asc';
    v_prefix := coalesce(prefix_param, '');
    v_start := CASE WHEN coalesce(next_token, '') <> '' THEN next_token ELSE coalesce(start_after, '') END;
    v_file_batch_size := LEAST(GREATEST(max_keys * 2, 100), 1000);

    -- Calculate upper bound for prefix filtering (bytewise, using COLLATE "C")
    IF v_prefix = '' THEN
        v_upper_bound := NULL;
    ELSIF right(v_prefix, 1) = delimiter_param THEN
        v_upper_bound := left(v_prefix, -1) || chr(ascii(delimiter_param) + 1);
    ELSE
        v_upper_bound := left(v_prefix, -1) || chr(ascii(right(v_prefix, 1)) + 1);
    END IF;

    -- Build batch query (dynamic SQL - called infrequently, amortized over many rows)
    IF v_is_asc THEN
        IF v_upper_bound IS NOT NULL THEN
            v_batch_query := 'SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata ' ||
                'FROM storage.objects o WHERE o.bucket_id = $1 AND o.name COLLATE "C" >= $2 ' ||
                'AND o.name COLLATE "C" < $3 ORDER BY o.name COLLATE "C" ASC LIMIT $4';
        ELSE
            v_batch_query := 'SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata ' ||
                'FROM storage.objects o WHERE o.bucket_id = $1 AND o.name COLLATE "C" >= $2 ' ||
                'ORDER BY o.name COLLATE "C" ASC LIMIT $4';
        END IF;
    ELSE
        IF v_upper_bound IS NOT NULL THEN
            v_batch_query := 'SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata ' ||
                'FROM storage.objects o WHERE o.bucket_id = $1 AND o.name COLLATE "C" < $2 ' ||
                'AND o.name COLLATE "C" >= $3 ORDER BY o.name COLLATE "C" DESC LIMIT $4';
        ELSE
            v_batch_query := 'SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata ' ||
                'FROM storage.objects o WHERE o.bucket_id = $1 AND o.name COLLATE "C" < $2 ' ||
                'ORDER BY o.name COLLATE "C" DESC LIMIT $4';
        END IF;
    END IF;

    -- ========================================================================
    -- SEEK INITIALIZATION: Determine starting position
    -- ========================================================================
    IF v_start = '' THEN
        IF v_is_asc THEN
            v_next_seek := v_prefix;
        ELSE
            -- DESC without cursor: find the last item in range
            IF v_upper_bound IS NOT NULL THEN
                SELECT o.name INTO v_next_seek FROM storage.objects o
                WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" >= v_prefix AND o.name COLLATE "C" < v_upper_bound
                ORDER BY o.name COLLATE "C" DESC LIMIT 1;
            ELSIF v_prefix <> '' THEN
                SELECT o.name INTO v_next_seek FROM storage.objects o
                WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" >= v_prefix
                ORDER BY o.name COLLATE "C" DESC LIMIT 1;
            ELSE
                SELECT o.name INTO v_next_seek FROM storage.objects o
                WHERE o.bucket_id = _bucket_id
                ORDER BY o.name COLLATE "C" DESC LIMIT 1;
            END IF;

            IF v_next_seek IS NOT NULL THEN
                v_next_seek := v_next_seek || delimiter_param;
            ELSE
                RETURN;
            END IF;
        END IF;
    ELSE
        -- Cursor provided: determine if it refers to a folder or leaf
        IF EXISTS (
            SELECT 1 FROM storage.objects o
            WHERE o.bucket_id = _bucket_id
              AND o.name COLLATE "C" LIKE v_start || delimiter_param || '%'
            LIMIT 1
        ) THEN
            -- Cursor refers to a folder
            IF v_is_asc THEN
                v_next_seek := v_start || chr(ascii(delimiter_param) + 1);
            ELSE
                v_next_seek := v_start || delimiter_param;
            END IF;
        ELSE
            -- Cursor refers to a leaf object
            IF v_is_asc THEN
                v_next_seek := v_start || delimiter_param;
            ELSE
                v_next_seek := v_start;
            END IF;
        END IF;
    END IF;

    -- ========================================================================
    -- MAIN LOOP: Hybrid peek-then-batch algorithm
    -- Uses STATIC SQL for peek (hot path) and DYNAMIC SQL for batch
    -- ========================================================================
    LOOP
        EXIT WHEN v_count >= max_keys;

        -- STEP 1: PEEK using STATIC SQL (plan cached, very fast)
        IF v_is_asc THEN
            IF v_upper_bound IS NOT NULL THEN
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" >= v_next_seek AND o.name COLLATE "C" < v_upper_bound
                ORDER BY o.name COLLATE "C" ASC LIMIT 1;
            ELSE
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" >= v_next_seek
                ORDER BY o.name COLLATE "C" ASC LIMIT 1;
            END IF;
        ELSE
            IF v_upper_bound IS NOT NULL THEN
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" < v_next_seek AND o.name COLLATE "C" >= v_prefix
                ORDER BY o.name COLLATE "C" DESC LIMIT 1;
            ELSIF v_prefix <> '' THEN
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" < v_next_seek AND o.name COLLATE "C" >= v_prefix
                ORDER BY o.name COLLATE "C" DESC LIMIT 1;
            ELSE
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = _bucket_id AND o.name COLLATE "C" < v_next_seek
                ORDER BY o.name COLLATE "C" DESC LIMIT 1;
            END IF;
        END IF;

        EXIT WHEN v_peek_name IS NULL;

        -- STEP 2: Check if this is a FOLDER or FILE
        v_common_prefix := storage.get_common_prefix(v_peek_name, v_prefix, delimiter_param);

        IF v_common_prefix IS NOT NULL THEN
            -- FOLDER: Emit and skip to next folder (no heap access needed)
            name := rtrim(v_common_prefix, delimiter_param);
            id := NULL;
            updated_at := NULL;
            created_at := NULL;
            last_accessed_at := NULL;
            metadata := NULL;
            RETURN NEXT;
            v_count := v_count + 1;

            -- Advance seek past the folder range
            IF v_is_asc THEN
                v_next_seek := left(v_common_prefix, -1) || chr(ascii(delimiter_param) + 1);
            ELSE
                v_next_seek := v_common_prefix;
            END IF;
        ELSE
            -- FILE: Batch fetch using DYNAMIC SQL (overhead amortized over many rows)
            -- For ASC: upper_bound is the exclusive upper limit (< condition)
            -- For DESC: prefix is the inclusive lower limit (>= condition)
            FOR v_current IN EXECUTE v_batch_query USING _bucket_id, v_next_seek,
                CASE WHEN v_is_asc THEN COALESCE(v_upper_bound, v_prefix) ELSE v_prefix END, v_file_batch_size
            LOOP
                v_common_prefix := storage.get_common_prefix(v_current.name, v_prefix, delimiter_param);

                IF v_common_prefix IS NOT NULL THEN
                    -- Hit a folder: exit batch, let peek handle it
                    v_next_seek := v_current.name;
                    EXIT;
                END IF;

                -- Emit file
                name := v_current.name;
                id := v_current.id;
                updated_at := v_current.updated_at;
                created_at := v_current.created_at;
                last_accessed_at := v_current.last_accessed_at;
                metadata := v_current.metadata;
                RETURN NEXT;
                v_count := v_count + 1;

                -- Advance seek past this file
                IF v_is_asc THEN
                    v_next_seek := v_current.name || delimiter_param;
                ELSE
                    v_next_seek := v_current.name;
                END IF;

                EXIT WHEN v_count >= max_keys;
            END LOOP;
        END IF;
    END LOOP;
END;
$_$;


--
-- TOC entry 1233 (class 1255 OID 17239)
-- Name: operation(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.operation() RETURNS text
    LANGUAGE plpgsql STABLE
    AS $$
BEGIN
    RETURN current_setting('storage.operation', true);
END;
$$;


--
-- TOC entry 945 (class 1255 OID 402852)
-- Name: protect_delete(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.protect_delete() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check if storage.allow_delete_query is set to 'true'
    IF COALESCE(current_setting('storage.allow_delete_query', true), 'false') != 'true' THEN
        RAISE EXCEPTION 'Direct deletion from storage tables is not allowed. Use the Storage API instead.'
            USING HINT = 'This prevents accidental data loss from orphaned objects.',
                  ERRCODE = '42501';
    END IF;
    RETURN NULL;
END;
$$;


--
-- TOC entry 977 (class 1255 OID 17240)
-- Name: search(text, text, integer, integer, integer, text, text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.search(prefix text, bucketname text, limits integer DEFAULT 100, levels integer DEFAULT 1, offsets integer DEFAULT 0, search text DEFAULT ''::text, sortcolumn text DEFAULT 'name'::text, sortorder text DEFAULT 'asc'::text) RETURNS TABLE(name text, id uuid, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone, metadata jsonb)
    LANGUAGE plpgsql STABLE
    AS $_$
DECLARE
    v_peek_name TEXT;
    v_current RECORD;
    v_common_prefix TEXT;
    v_delimiter CONSTANT TEXT := '/';

    -- Configuration
    v_limit INT;
    v_prefix TEXT;
    v_prefix_lower TEXT;
    v_is_asc BOOLEAN;
    v_order_by TEXT;
    v_sort_order TEXT;
    v_upper_bound TEXT;
    v_file_batch_size INT;

    -- Dynamic SQL for batch query only
    v_batch_query TEXT;

    -- Seek state
    v_next_seek TEXT;
    v_count INT := 0;
    v_skipped INT := 0;
BEGIN
    -- ========================================================================
    -- INITIALIZATION
    -- ========================================================================
    v_limit := LEAST(coalesce(limits, 100), 1500);
    v_prefix := coalesce(prefix, '') || coalesce(search, '');
    v_prefix_lower := lower(v_prefix);
    v_is_asc := lower(coalesce(sortorder, 'asc')) = 'asc';
    v_file_batch_size := LEAST(GREATEST(v_limit * 2, 100), 1000);

    -- Validate sort column
    CASE lower(coalesce(sortcolumn, 'name'))
        WHEN 'name' THEN v_order_by := 'name';
        WHEN 'updated_at' THEN v_order_by := 'updated_at';
        WHEN 'created_at' THEN v_order_by := 'created_at';
        WHEN 'last_accessed_at' THEN v_order_by := 'last_accessed_at';
        ELSE v_order_by := 'name';
    END CASE;

    v_sort_order := CASE WHEN v_is_asc THEN 'asc' ELSE 'desc' END;

    -- ========================================================================
    -- NON-NAME SORTING: Use path_tokens approach (unchanged)
    -- ========================================================================
    IF v_order_by != 'name' THEN
        RETURN QUERY EXECUTE format(
            $sql$
            WITH folders AS (
                SELECT path_tokens[$1] AS folder
                FROM storage.objects
                WHERE objects.name ILIKE $2 || '%%'
                  AND bucket_id = $3
                  AND array_length(objects.path_tokens, 1) <> $1
                GROUP BY folder
                ORDER BY folder %s
            )
            (SELECT folder AS "name",
                   NULL::uuid AS id,
                   NULL::timestamptz AS updated_at,
                   NULL::timestamptz AS created_at,
                   NULL::timestamptz AS last_accessed_at,
                   NULL::jsonb AS metadata FROM folders)
            UNION ALL
            (SELECT path_tokens[$1] AS "name",
                   id, updated_at, created_at, last_accessed_at, metadata
             FROM storage.objects
             WHERE objects.name ILIKE $2 || '%%'
               AND bucket_id = $3
               AND array_length(objects.path_tokens, 1) = $1
             ORDER BY %I %s)
            LIMIT $4 OFFSET $5
            $sql$, v_sort_order, v_order_by, v_sort_order
        ) USING levels, v_prefix, bucketname, v_limit, offsets;
        RETURN;
    END IF;

    -- ========================================================================
    -- NAME SORTING: Hybrid skip-scan with batch optimization
    -- ========================================================================

    -- Calculate upper bound for prefix filtering
    IF v_prefix_lower = '' THEN
        v_upper_bound := NULL;
    ELSIF right(v_prefix_lower, 1) = v_delimiter THEN
        v_upper_bound := left(v_prefix_lower, -1) || chr(ascii(v_delimiter) + 1);
    ELSE
        v_upper_bound := left(v_prefix_lower, -1) || chr(ascii(right(v_prefix_lower, 1)) + 1);
    END IF;

    -- Build batch query (dynamic SQL - called infrequently, amortized over many rows)
    IF v_is_asc THEN
        IF v_upper_bound IS NOT NULL THEN
            v_batch_query := 'SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata ' ||
                'FROM storage.objects o WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" >= $2 ' ||
                'AND lower(o.name) COLLATE "C" < $3 ORDER BY lower(o.name) COLLATE "C" ASC LIMIT $4';
        ELSE
            v_batch_query := 'SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata ' ||
                'FROM storage.objects o WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" >= $2 ' ||
                'ORDER BY lower(o.name) COLLATE "C" ASC LIMIT $4';
        END IF;
    ELSE
        IF v_upper_bound IS NOT NULL THEN
            v_batch_query := 'SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata ' ||
                'FROM storage.objects o WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" < $2 ' ||
                'AND lower(o.name) COLLATE "C" >= $3 ORDER BY lower(o.name) COLLATE "C" DESC LIMIT $4';
        ELSE
            v_batch_query := 'SELECT o.name, o.id, o.updated_at, o.created_at, o.last_accessed_at, o.metadata ' ||
                'FROM storage.objects o WHERE o.bucket_id = $1 AND lower(o.name) COLLATE "C" < $2 ' ||
                'ORDER BY lower(o.name) COLLATE "C" DESC LIMIT $4';
        END IF;
    END IF;

    -- Initialize seek position
    IF v_is_asc THEN
        v_next_seek := v_prefix_lower;
    ELSE
        -- DESC: find the last item in range first (static SQL)
        IF v_upper_bound IS NOT NULL THEN
            SELECT o.name INTO v_peek_name FROM storage.objects o
            WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" >= v_prefix_lower AND lower(o.name) COLLATE "C" < v_upper_bound
            ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1;
        ELSIF v_prefix_lower <> '' THEN
            SELECT o.name INTO v_peek_name FROM storage.objects o
            WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" >= v_prefix_lower
            ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1;
        ELSE
            SELECT o.name INTO v_peek_name FROM storage.objects o
            WHERE o.bucket_id = bucketname
            ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1;
        END IF;

        IF v_peek_name IS NOT NULL THEN
            v_next_seek := lower(v_peek_name) || v_delimiter;
        ELSE
            RETURN;
        END IF;
    END IF;

    -- ========================================================================
    -- MAIN LOOP: Hybrid peek-then-batch algorithm
    -- Uses STATIC SQL for peek (hot path) and DYNAMIC SQL for batch
    -- ========================================================================
    LOOP
        EXIT WHEN v_count >= v_limit;

        -- STEP 1: PEEK using STATIC SQL (plan cached, very fast)
        IF v_is_asc THEN
            IF v_upper_bound IS NOT NULL THEN
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" >= v_next_seek AND lower(o.name) COLLATE "C" < v_upper_bound
                ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1;
            ELSE
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" >= v_next_seek
                ORDER BY lower(o.name) COLLATE "C" ASC LIMIT 1;
            END IF;
        ELSE
            IF v_upper_bound IS NOT NULL THEN
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" < v_next_seek AND lower(o.name) COLLATE "C" >= v_prefix_lower
                ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1;
            ELSIF v_prefix_lower <> '' THEN
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" < v_next_seek AND lower(o.name) COLLATE "C" >= v_prefix_lower
                ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1;
            ELSE
                SELECT o.name INTO v_peek_name FROM storage.objects o
                WHERE o.bucket_id = bucketname AND lower(o.name) COLLATE "C" < v_next_seek
                ORDER BY lower(o.name) COLLATE "C" DESC LIMIT 1;
            END IF;
        END IF;

        EXIT WHEN v_peek_name IS NULL;

        -- STEP 2: Check if this is a FOLDER or FILE
        v_common_prefix := storage.get_common_prefix(lower(v_peek_name), v_prefix_lower, v_delimiter);

        IF v_common_prefix IS NOT NULL THEN
            -- FOLDER: Handle offset, emit if needed, skip to next folder
            IF v_skipped < offsets THEN
                v_skipped := v_skipped + 1;
            ELSE
                name := split_part(rtrim(storage.get_common_prefix(v_peek_name, v_prefix, v_delimiter), v_delimiter), v_delimiter, levels);
                id := NULL;
                updated_at := NULL;
                created_at := NULL;
                last_accessed_at := NULL;
                metadata := NULL;
                RETURN NEXT;
                v_count := v_count + 1;
            END IF;

            -- Advance seek past the folder range
            IF v_is_asc THEN
                v_next_seek := lower(left(v_common_prefix, -1)) || chr(ascii(v_delimiter) + 1);
            ELSE
                v_next_seek := lower(v_common_prefix);
            END IF;
        ELSE
            -- FILE: Batch fetch using DYNAMIC SQL (overhead amortized over many rows)
            -- For ASC: upper_bound is the exclusive upper limit (< condition)
            -- For DESC: prefix_lower is the inclusive lower limit (>= condition)
            FOR v_current IN EXECUTE v_batch_query
                USING bucketname, v_next_seek,
                    CASE WHEN v_is_asc THEN COALESCE(v_upper_bound, v_prefix_lower) ELSE v_prefix_lower END, v_file_batch_size
            LOOP
                v_common_prefix := storage.get_common_prefix(lower(v_current.name), v_prefix_lower, v_delimiter);

                IF v_common_prefix IS NOT NULL THEN
                    -- Hit a folder: exit batch, let peek handle it
                    v_next_seek := lower(v_current.name);
                    EXIT;
                END IF;

                -- Handle offset skipping
                IF v_skipped < offsets THEN
                    v_skipped := v_skipped + 1;
                ELSE
                    -- Emit file
                    name := split_part(v_current.name, v_delimiter, levels);
                    id := v_current.id;
                    updated_at := v_current.updated_at;
                    created_at := v_current.created_at;
                    last_accessed_at := v_current.last_accessed_at;
                    metadata := v_current.metadata;
                    RETURN NEXT;
                    v_count := v_count + 1;
                END IF;

                -- Advance seek past this file
                IF v_is_asc THEN
                    v_next_seek := lower(v_current.name) || v_delimiter;
                ELSE
                    v_next_seek := lower(v_current.name);
                END IF;

                EXIT WHEN v_count >= v_limit;
            END LOOP;
        END IF;
    END LOOP;
END;
$_$;


--
-- TOC entry 811 (class 1255 OID 402850)
-- Name: search_by_timestamp(text, text, integer, integer, text, text, text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.search_by_timestamp(p_prefix text, p_bucket_id text, p_limit integer, p_level integer, p_start_after text, p_sort_order text, p_sort_column text, p_sort_column_after text) RETURNS TABLE(key text, name text, id uuid, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone, metadata jsonb)
    LANGUAGE plpgsql STABLE
    AS $_$
DECLARE
    v_cursor_op text;
    v_query text;
    v_prefix text;
BEGIN
    v_prefix := coalesce(p_prefix, '');

    IF p_sort_order = 'asc' THEN
        v_cursor_op := '>';
    ELSE
        v_cursor_op := '<';
    END IF;

    v_query := format($sql$
        WITH raw_objects AS (
            SELECT
                o.name AS obj_name,
                o.id AS obj_id,
                o.updated_at AS obj_updated_at,
                o.created_at AS obj_created_at,
                o.last_accessed_at AS obj_last_accessed_at,
                o.metadata AS obj_metadata,
                storage.get_common_prefix(o.name, $1, '/') AS common_prefix
            FROM storage.objects o
            WHERE o.bucket_id = $2
              AND o.name COLLATE "C" LIKE $1 || '%%'
        ),
        -- Aggregate common prefixes (folders)
        -- Both created_at and updated_at use MIN(obj_created_at) to match the old prefixes table behavior
        aggregated_prefixes AS (
            SELECT
                rtrim(common_prefix, '/') AS name,
                NULL::uuid AS id,
                MIN(obj_created_at) AS updated_at,
                MIN(obj_created_at) AS created_at,
                NULL::timestamptz AS last_accessed_at,
                NULL::jsonb AS metadata,
                TRUE AS is_prefix
            FROM raw_objects
            WHERE common_prefix IS NOT NULL
            GROUP BY common_prefix
        ),
        leaf_objects AS (
            SELECT
                obj_name AS name,
                obj_id AS id,
                obj_updated_at AS updated_at,
                obj_created_at AS created_at,
                obj_last_accessed_at AS last_accessed_at,
                obj_metadata AS metadata,
                FALSE AS is_prefix
            FROM raw_objects
            WHERE common_prefix IS NULL
        ),
        combined AS (
            SELECT * FROM aggregated_prefixes
            UNION ALL
            SELECT * FROM leaf_objects
        ),
        filtered AS (
            SELECT *
            FROM combined
            WHERE (
                $5 = ''
                OR ROW(
                    date_trunc('milliseconds', %I),
                    name COLLATE "C"
                ) %s ROW(
                    COALESCE(NULLIF($6, '')::timestamptz, 'epoch'::timestamptz),
                    $5
                )
            )
        )
        SELECT
            split_part(name, '/', $3) AS key,
            name,
            id,
            updated_at,
            created_at,
            last_accessed_at,
            metadata
        FROM filtered
        ORDER BY
            COALESCE(date_trunc('milliseconds', %I), 'epoch'::timestamptz) %s,
            name COLLATE "C" %s
        LIMIT $4
    $sql$,
        p_sort_column,
        v_cursor_op,
        p_sort_column,
        p_sort_order,
        p_sort_order
    );

    RETURN QUERY EXECUTE v_query
    USING v_prefix, p_bucket_id, p_level, p_limit, p_start_after, p_sort_column_after;
END;
$_$;


--
-- TOC entry 951 (class 1255 OID 62331)
-- Name: search_legacy_v1(text, text, integer, integer, integer, text, text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.search_legacy_v1(prefix text, bucketname text, limits integer DEFAULT 100, levels integer DEFAULT 1, offsets integer DEFAULT 0, search text DEFAULT ''::text, sortcolumn text DEFAULT 'name'::text, sortorder text DEFAULT 'asc'::text) RETURNS TABLE(name text, id uuid, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone, metadata jsonb)
    LANGUAGE plpgsql STABLE
    AS $_$
declare
    v_order_by text;
    v_sort_order text;
begin
    case
        when sortcolumn = 'name' then
            v_order_by = 'name';
        when sortcolumn = 'updated_at' then
            v_order_by = 'updated_at';
        when sortcolumn = 'created_at' then
            v_order_by = 'created_at';
        when sortcolumn = 'last_accessed_at' then
            v_order_by = 'last_accessed_at';
        else
            v_order_by = 'name';
        end case;

    case
        when sortorder = 'asc' then
            v_sort_order = 'asc';
        when sortorder = 'desc' then
            v_sort_order = 'desc';
        else
            v_sort_order = 'asc';
        end case;

    v_order_by = v_order_by || ' ' || v_sort_order;

    return query execute
        'with folders as (
           select path_tokens[$1] as folder
           from storage.objects
             where objects.name ilike $2 || $3 || ''%''
               and bucket_id = $4
               and array_length(objects.path_tokens, 1) <> $1
           group by folder
           order by folder ' || v_sort_order || '
     )
     (select folder as "name",
            null as id,
            null as updated_at,
            null as created_at,
            null as last_accessed_at,
            null as metadata from folders)
     union all
     (select path_tokens[$1] as "name",
            id,
            updated_at,
            created_at,
            last_accessed_at,
            metadata
     from storage.objects
     where objects.name ilike $2 || $3 || ''%''
       and bucket_id = $4
       and array_length(objects.path_tokens, 1) = $1
     order by ' || v_order_by || ')
     limit $5
     offset $6' using levels, prefix, search, bucketname, limits, offsets;
end;
$_$;


--
-- TOC entry 796 (class 1255 OID 102269)
-- Name: search_v2(text, text, integer, integer, text, text, text, text); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.search_v2(prefix text, bucket_name text, limits integer DEFAULT 100, levels integer DEFAULT 1, start_after text DEFAULT ''::text, sort_order text DEFAULT 'asc'::text, sort_column text DEFAULT 'name'::text, sort_column_after text DEFAULT ''::text) RETURNS TABLE(key text, name text, id uuid, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone, metadata jsonb)
    LANGUAGE plpgsql STABLE
    AS $$
DECLARE
    v_sort_col text;
    v_sort_ord text;
    v_limit int;
BEGIN
    -- Cap limit to maximum of 1500 records
    v_limit := LEAST(coalesce(limits, 100), 1500);

    -- Validate and normalize sort_order
    v_sort_ord := lower(coalesce(sort_order, 'asc'));
    IF v_sort_ord NOT IN ('asc', 'desc') THEN
        v_sort_ord := 'asc';
    END IF;

    -- Validate and normalize sort_column
    v_sort_col := lower(coalesce(sort_column, 'name'));
    IF v_sort_col NOT IN ('name', 'updated_at', 'created_at') THEN
        v_sort_col := 'name';
    END IF;

    -- Route to appropriate implementation
    IF v_sort_col = 'name' THEN
        -- Use list_objects_with_delimiter for name sorting (most efficient: O(k * log n))
        RETURN QUERY
        SELECT
            split_part(l.name, '/', levels) AS key,
            l.name AS name,
            l.id,
            l.updated_at,
            l.created_at,
            l.last_accessed_at,
            l.metadata
        FROM storage.list_objects_with_delimiter(
            bucket_name,
            coalesce(prefix, ''),
            '/',
            v_limit,
            start_after,
            '',
            v_sort_ord
        ) l;
    ELSE
        -- Use aggregation approach for timestamp sorting
        -- Not efficient for large datasets but supports correct pagination
        RETURN QUERY SELECT * FROM storage.search_by_timestamp(
            prefix, bucket_name, v_limit, levels, start_after,
            v_sort_ord, v_sort_col, sort_column_after
        );
    END IF;
END;
$$;


--
-- TOC entry 661 (class 1255 OID 17241)
-- Name: update_updated_at_column(); Type: FUNCTION; Schema: storage; Owner: -
--

CREATE FUNCTION storage.update_updated_at_column() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW; 
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 359 (class 1259 OID 17242)
-- Name: audit_log_entries; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.audit_log_entries (
    instance_id uuid,
    id uuid NOT NULL,
    payload json,
    created_at timestamp with time zone,
    ip_address character varying(64) DEFAULT ''::character varying NOT NULL
);


--
-- TOC entry 5394 (class 0 OID 0)
-- Dependencies: 359
-- Name: TABLE audit_log_entries; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.audit_log_entries IS 'Auth: Audit trail for user actions.';


--
-- TOC entry 416 (class 1259 OID 971157)
-- Name: custom_oauth_providers; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.custom_oauth_providers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    provider_type text NOT NULL,
    identifier text NOT NULL,
    name text NOT NULL,
    client_id text NOT NULL,
    client_secret text NOT NULL,
    acceptable_client_ids text[] DEFAULT '{}'::text[] NOT NULL,
    scopes text[] DEFAULT '{}'::text[] NOT NULL,
    pkce_enabled boolean DEFAULT true NOT NULL,
    attribute_mapping jsonb DEFAULT '{}'::jsonb NOT NULL,
    authorization_params jsonb DEFAULT '{}'::jsonb NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    email_optional boolean DEFAULT false NOT NULL,
    issuer text,
    discovery_url text,
    skip_nonce_check boolean DEFAULT false NOT NULL,
    cached_discovery jsonb,
    discovery_cached_at timestamp with time zone,
    authorization_url text,
    token_url text,
    userinfo_url text,
    jwks_uri text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT custom_oauth_providers_authorization_url_https CHECK (((authorization_url IS NULL) OR (authorization_url ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_authorization_url_length CHECK (((authorization_url IS NULL) OR (char_length(authorization_url) <= 2048))),
    CONSTRAINT custom_oauth_providers_client_id_length CHECK (((char_length(client_id) >= 1) AND (char_length(client_id) <= 512))),
    CONSTRAINT custom_oauth_providers_discovery_url_length CHECK (((discovery_url IS NULL) OR (char_length(discovery_url) <= 2048))),
    CONSTRAINT custom_oauth_providers_identifier_format CHECK ((identifier ~ '^[a-z0-9][a-z0-9:-]{0,48}[a-z0-9]$'::text)),
    CONSTRAINT custom_oauth_providers_issuer_length CHECK (((issuer IS NULL) OR ((char_length(issuer) >= 1) AND (char_length(issuer) <= 2048)))),
    CONSTRAINT custom_oauth_providers_jwks_uri_https CHECK (((jwks_uri IS NULL) OR (jwks_uri ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_jwks_uri_length CHECK (((jwks_uri IS NULL) OR (char_length(jwks_uri) <= 2048))),
    CONSTRAINT custom_oauth_providers_name_length CHECK (((char_length(name) >= 1) AND (char_length(name) <= 100))),
    CONSTRAINT custom_oauth_providers_oauth2_requires_endpoints CHECK (((provider_type <> 'oauth2'::text) OR ((authorization_url IS NOT NULL) AND (token_url IS NOT NULL) AND (userinfo_url IS NOT NULL)))),
    CONSTRAINT custom_oauth_providers_oidc_discovery_url_https CHECK (((provider_type <> 'oidc'::text) OR (discovery_url IS NULL) OR (discovery_url ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_oidc_issuer_https CHECK (((provider_type <> 'oidc'::text) OR (issuer IS NULL) OR (issuer ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_oidc_requires_issuer CHECK (((provider_type <> 'oidc'::text) OR (issuer IS NOT NULL))),
    CONSTRAINT custom_oauth_providers_provider_type_check CHECK ((provider_type = ANY (ARRAY['oauth2'::text, 'oidc'::text]))),
    CONSTRAINT custom_oauth_providers_token_url_https CHECK (((token_url IS NULL) OR (token_url ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_token_url_length CHECK (((token_url IS NULL) OR (char_length(token_url) <= 2048))),
    CONSTRAINT custom_oauth_providers_userinfo_url_https CHECK (((userinfo_url IS NULL) OR (userinfo_url ~~ 'https://%'::text))),
    CONSTRAINT custom_oauth_providers_userinfo_url_length CHECK (((userinfo_url IS NULL) OR (char_length(userinfo_url) <= 2048)))
);


--
-- TOC entry 360 (class 1259 OID 17248)
-- Name: flow_state; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.flow_state (
    id uuid NOT NULL,
    user_id uuid,
    auth_code text,
    code_challenge_method auth.code_challenge_method,
    code_challenge text,
    provider_type text NOT NULL,
    provider_access_token text,
    provider_refresh_token text,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    authentication_method text NOT NULL,
    auth_code_issued_at timestamp with time zone,
    invite_token text,
    referrer text,
    oauth_client_state_id uuid,
    linking_target_id uuid,
    email_optional boolean DEFAULT false NOT NULL
);


--
-- TOC entry 5395 (class 0 OID 0)
-- Dependencies: 360
-- Name: TABLE flow_state; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.flow_state IS 'Stores metadata for all OAuth/SSO login flows';


--
-- TOC entry 361 (class 1259 OID 17253)
-- Name: identities; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.identities (
    provider_id text NOT NULL,
    user_id uuid NOT NULL,
    identity_data jsonb NOT NULL,
    provider text NOT NULL,
    last_sign_in_at timestamp with time zone,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    email text GENERATED ALWAYS AS (lower((identity_data ->> 'email'::text))) STORED,
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- TOC entry 5396 (class 0 OID 0)
-- Dependencies: 361
-- Name: TABLE identities; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.identities IS 'Auth: Stores identities associated to a user.';


--
-- TOC entry 5397 (class 0 OID 0)
-- Dependencies: 361
-- Name: COLUMN identities.email; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.identities.email IS 'Auth: Email is a generated column that references the optional email property in the identity_data';


--
-- TOC entry 362 (class 1259 OID 17260)
-- Name: instances; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.instances (
    id uuid NOT NULL,
    uuid uuid,
    raw_base_config text,
    created_at timestamp with time zone,
    updated_at timestamp with time zone
);


--
-- TOC entry 5398 (class 0 OID 0)
-- Dependencies: 362
-- Name: TABLE instances; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.instances IS 'Auth: Manages users across multiple sites.';


--
-- TOC entry 363 (class 1259 OID 17265)
-- Name: mfa_amr_claims; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.mfa_amr_claims (
    session_id uuid NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    authentication_method text NOT NULL,
    id uuid NOT NULL
);


--
-- TOC entry 5399 (class 0 OID 0)
-- Dependencies: 363
-- Name: TABLE mfa_amr_claims; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.mfa_amr_claims IS 'auth: stores authenticator method reference claims for multi factor authentication';


--
-- TOC entry 364 (class 1259 OID 17270)
-- Name: mfa_challenges; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.mfa_challenges (
    id uuid NOT NULL,
    factor_id uuid NOT NULL,
    created_at timestamp with time zone NOT NULL,
    verified_at timestamp with time zone,
    ip_address inet NOT NULL,
    otp_code text,
    web_authn_session_data jsonb
);


--
-- TOC entry 5400 (class 0 OID 0)
-- Dependencies: 364
-- Name: TABLE mfa_challenges; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.mfa_challenges IS 'auth: stores metadata about challenge requests made';


--
-- TOC entry 365 (class 1259 OID 17275)
-- Name: mfa_factors; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.mfa_factors (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    friendly_name text,
    factor_type auth.factor_type NOT NULL,
    status auth.factor_status NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    secret text,
    phone text,
    last_challenged_at timestamp with time zone,
    web_authn_credential jsonb,
    web_authn_aaguid uuid,
    last_webauthn_challenge_data jsonb
);


--
-- TOC entry 5401 (class 0 OID 0)
-- Dependencies: 365
-- Name: TABLE mfa_factors; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.mfa_factors IS 'auth: stores metadata about factors';


--
-- TOC entry 5402 (class 0 OID 0)
-- Dependencies: 365
-- Name: COLUMN mfa_factors.last_webauthn_challenge_data; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.mfa_factors.last_webauthn_challenge_data IS 'Stores the latest WebAuthn challenge data including attestation/assertion for customer verification';


--
-- TOC entry 400 (class 1259 OID 117319)
-- Name: oauth_authorizations; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.oauth_authorizations (
    id uuid NOT NULL,
    authorization_id text NOT NULL,
    client_id uuid NOT NULL,
    user_id uuid,
    redirect_uri text NOT NULL,
    scope text NOT NULL,
    state text,
    resource text,
    code_challenge text,
    code_challenge_method auth.code_challenge_method,
    response_type auth.oauth_response_type DEFAULT 'code'::auth.oauth_response_type NOT NULL,
    status auth.oauth_authorization_status DEFAULT 'pending'::auth.oauth_authorization_status NOT NULL,
    authorization_code text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone DEFAULT (now() + '00:03:00'::interval) NOT NULL,
    approved_at timestamp with time zone,
    nonce text,
    CONSTRAINT oauth_authorizations_authorization_code_length CHECK ((char_length(authorization_code) <= 255)),
    CONSTRAINT oauth_authorizations_code_challenge_length CHECK ((char_length(code_challenge) <= 128)),
    CONSTRAINT oauth_authorizations_expires_at_future CHECK ((expires_at > created_at)),
    CONSTRAINT oauth_authorizations_nonce_length CHECK ((char_length(nonce) <= 255)),
    CONSTRAINT oauth_authorizations_redirect_uri_length CHECK ((char_length(redirect_uri) <= 2048)),
    CONSTRAINT oauth_authorizations_resource_length CHECK ((char_length(resource) <= 2048)),
    CONSTRAINT oauth_authorizations_scope_length CHECK ((char_length(scope) <= 4096)),
    CONSTRAINT oauth_authorizations_state_length CHECK ((char_length(state) <= 4096))
);


--
-- TOC entry 405 (class 1259 OID 163036)
-- Name: oauth_client_states; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.oauth_client_states (
    id uuid NOT NULL,
    provider_type text NOT NULL,
    code_verifier text,
    created_at timestamp with time zone NOT NULL
);


--
-- TOC entry 5403 (class 0 OID 0)
-- Dependencies: 405
-- Name: TABLE oauth_client_states; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.oauth_client_states IS 'Stores OAuth states for third-party provider authentication flows where Supabase acts as the OAuth client.';


--
-- TOC entry 394 (class 1259 OID 64567)
-- Name: oauth_clients; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.oauth_clients (
    id uuid NOT NULL,
    client_secret_hash text,
    registration_type auth.oauth_registration_type NOT NULL,
    redirect_uris text NOT NULL,
    grant_types text NOT NULL,
    client_name text,
    client_uri text,
    logo_uri text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    deleted_at timestamp with time zone,
    client_type auth.oauth_client_type DEFAULT 'confidential'::auth.oauth_client_type NOT NULL,
    token_endpoint_auth_method text NOT NULL,
    CONSTRAINT oauth_clients_client_name_length CHECK ((char_length(client_name) <= 1024)),
    CONSTRAINT oauth_clients_client_uri_length CHECK ((char_length(client_uri) <= 2048)),
    CONSTRAINT oauth_clients_logo_uri_length CHECK ((char_length(logo_uri) <= 2048)),
    CONSTRAINT oauth_clients_token_endpoint_auth_method_check CHECK ((token_endpoint_auth_method = ANY (ARRAY['client_secret_basic'::text, 'client_secret_post'::text, 'none'::text])))
);


--
-- TOC entry 401 (class 1259 OID 117352)
-- Name: oauth_consents; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.oauth_consents (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    client_id uuid NOT NULL,
    scopes text NOT NULL,
    granted_at timestamp with time zone DEFAULT now() NOT NULL,
    revoked_at timestamp with time zone,
    CONSTRAINT oauth_consents_revoked_after_granted CHECK (((revoked_at IS NULL) OR (revoked_at >= granted_at))),
    CONSTRAINT oauth_consents_scopes_length CHECK ((char_length(scopes) <= 2048)),
    CONSTRAINT oauth_consents_scopes_not_empty CHECK ((char_length(TRIM(BOTH FROM scopes)) > 0))
);


--
-- TOC entry 366 (class 1259 OID 17280)
-- Name: one_time_tokens; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.one_time_tokens (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    token_type auth.one_time_token_type NOT NULL,
    token_hash text NOT NULL,
    relates_to text NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT one_time_tokens_token_hash_check CHECK ((char_length(token_hash) > 0))
);


--
-- TOC entry 367 (class 1259 OID 17288)
-- Name: refresh_tokens; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.refresh_tokens (
    instance_id uuid,
    id bigint NOT NULL,
    token character varying(255),
    user_id character varying(255),
    revoked boolean,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    parent character varying(255),
    session_id uuid
);


--
-- TOC entry 5404 (class 0 OID 0)
-- Dependencies: 367
-- Name: TABLE refresh_tokens; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.refresh_tokens IS 'Auth: Store of tokens used to refresh JWT tokens once they expire.';


--
-- TOC entry 368 (class 1259 OID 17293)
-- Name: refresh_tokens_id_seq; Type: SEQUENCE; Schema: auth; Owner: -
--

CREATE SEQUENCE auth.refresh_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5405 (class 0 OID 0)
-- Dependencies: 368
-- Name: refresh_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: auth; Owner: -
--

ALTER SEQUENCE auth.refresh_tokens_id_seq OWNED BY auth.refresh_tokens.id;


--
-- TOC entry 369 (class 1259 OID 17294)
-- Name: saml_providers; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.saml_providers (
    id uuid NOT NULL,
    sso_provider_id uuid NOT NULL,
    entity_id text NOT NULL,
    metadata_xml text NOT NULL,
    metadata_url text,
    attribute_mapping jsonb,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    name_id_format text,
    CONSTRAINT "entity_id not empty" CHECK ((char_length(entity_id) > 0)),
    CONSTRAINT "metadata_url not empty" CHECK (((metadata_url = NULL::text) OR (char_length(metadata_url) > 0))),
    CONSTRAINT "metadata_xml not empty" CHECK ((char_length(metadata_xml) > 0))
);


--
-- TOC entry 5406 (class 0 OID 0)
-- Dependencies: 369
-- Name: TABLE saml_providers; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.saml_providers IS 'Auth: Manages SAML Identity Provider connections.';


--
-- TOC entry 370 (class 1259 OID 17302)
-- Name: saml_relay_states; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.saml_relay_states (
    id uuid NOT NULL,
    sso_provider_id uuid NOT NULL,
    request_id text NOT NULL,
    for_email text,
    redirect_to text,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    flow_state_id uuid,
    CONSTRAINT "request_id not empty" CHECK ((char_length(request_id) > 0))
);


--
-- TOC entry 5407 (class 0 OID 0)
-- Dependencies: 370
-- Name: TABLE saml_relay_states; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.saml_relay_states IS 'Auth: Contains SAML Relay State information for each Service Provider initiated login.';


--
-- TOC entry 371 (class 1259 OID 17308)
-- Name: schema_migrations; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.schema_migrations (
    version character varying(255) NOT NULL
);


--
-- TOC entry 5408 (class 0 OID 0)
-- Dependencies: 371
-- Name: TABLE schema_migrations; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.schema_migrations IS 'Auth: Manages updates to the auth system.';


--
-- TOC entry 372 (class 1259 OID 17311)
-- Name: sessions; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.sessions (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    factor_id uuid,
    aal auth.aal_level,
    not_after timestamp with time zone,
    refreshed_at timestamp without time zone,
    user_agent text,
    ip inet,
    tag text,
    oauth_client_id uuid,
    refresh_token_hmac_key text,
    refresh_token_counter bigint,
    scopes text,
    CONSTRAINT sessions_scopes_length CHECK ((char_length(scopes) <= 4096))
);


--
-- TOC entry 5409 (class 0 OID 0)
-- Dependencies: 372
-- Name: TABLE sessions; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.sessions IS 'Auth: Stores session data associated to a user.';


--
-- TOC entry 5410 (class 0 OID 0)
-- Dependencies: 372
-- Name: COLUMN sessions.not_after; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.sessions.not_after IS 'Auth: Not after is a nullable column that contains a timestamp after which the session should be regarded as expired.';


--
-- TOC entry 5411 (class 0 OID 0)
-- Dependencies: 372
-- Name: COLUMN sessions.refresh_token_hmac_key; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.sessions.refresh_token_hmac_key IS 'Holds a HMAC-SHA256 key used to sign refresh tokens for this session.';


--
-- TOC entry 5412 (class 0 OID 0)
-- Dependencies: 372
-- Name: COLUMN sessions.refresh_token_counter; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.sessions.refresh_token_counter IS 'Holds the ID (counter) of the last issued refresh token.';


--
-- TOC entry 373 (class 1259 OID 17316)
-- Name: sso_domains; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.sso_domains (
    id uuid NOT NULL,
    sso_provider_id uuid NOT NULL,
    domain text NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    CONSTRAINT "domain not empty" CHECK ((char_length(domain) > 0))
);


--
-- TOC entry 5413 (class 0 OID 0)
-- Dependencies: 373
-- Name: TABLE sso_domains; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.sso_domains IS 'Auth: Manages SSO email address domain mapping to an SSO Identity Provider.';


--
-- TOC entry 374 (class 1259 OID 17322)
-- Name: sso_providers; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.sso_providers (
    id uuid NOT NULL,
    resource_id text,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    disabled boolean,
    CONSTRAINT "resource_id not empty" CHECK (((resource_id = NULL::text) OR (char_length(resource_id) > 0)))
);


--
-- TOC entry 5414 (class 0 OID 0)
-- Dependencies: 374
-- Name: TABLE sso_providers; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.sso_providers IS 'Auth: Manages SSO identity provider information; see saml_providers for SAML.';


--
-- TOC entry 5415 (class 0 OID 0)
-- Dependencies: 374
-- Name: COLUMN sso_providers.resource_id; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.sso_providers.resource_id IS 'Auth: Uniquely identifies a SSO provider according to a user-chosen resource ID (case insensitive), useful in infrastructure as code.';


--
-- TOC entry 375 (class 1259 OID 17328)
-- Name: users; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.users (
    instance_id uuid,
    id uuid NOT NULL,
    aud character varying(255),
    role character varying(255),
    email character varying(255),
    encrypted_password character varying(255),
    email_confirmed_at timestamp with time zone,
    invited_at timestamp with time zone,
    confirmation_token character varying(255),
    confirmation_sent_at timestamp with time zone,
    recovery_token character varying(255),
    recovery_sent_at timestamp with time zone,
    email_change_token_new character varying(255),
    email_change character varying(255),
    email_change_sent_at timestamp with time zone,
    last_sign_in_at timestamp with time zone,
    raw_app_meta_data jsonb,
    raw_user_meta_data jsonb,
    is_super_admin boolean,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    phone text DEFAULT NULL::character varying,
    phone_confirmed_at timestamp with time zone,
    phone_change text DEFAULT ''::character varying,
    phone_change_token character varying(255) DEFAULT ''::character varying,
    phone_change_sent_at timestamp with time zone,
    confirmed_at timestamp with time zone GENERATED ALWAYS AS (LEAST(email_confirmed_at, phone_confirmed_at)) STORED,
    email_change_token_current character varying(255) DEFAULT ''::character varying,
    email_change_confirm_status smallint DEFAULT 0,
    banned_until timestamp with time zone,
    reauthentication_token character varying(255) DEFAULT ''::character varying,
    reauthentication_sent_at timestamp with time zone,
    is_sso_user boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    is_anonymous boolean DEFAULT false NOT NULL,
    CONSTRAINT users_email_change_confirm_status_check CHECK (((email_change_confirm_status >= 0) AND (email_change_confirm_status <= 2)))
);


--
-- TOC entry 5416 (class 0 OID 0)
-- Dependencies: 375
-- Name: TABLE users; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON TABLE auth.users IS 'Auth: Stores user login data within a secure schema.';


--
-- TOC entry 5417 (class 0 OID 0)
-- Dependencies: 375
-- Name: COLUMN users.is_sso_user; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON COLUMN auth.users.is_sso_user IS 'Auth: Set this column to true when the account comes from SSO. These accounts can have duplicate emails.';


--
-- TOC entry 418 (class 1259 OID 981276)
-- Name: webauthn_challenges; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.webauthn_challenges (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    challenge_type text NOT NULL,
    session_data jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    CONSTRAINT webauthn_challenges_challenge_type_check CHECK ((challenge_type = ANY (ARRAY['signup'::text, 'registration'::text, 'authentication'::text])))
);


--
-- TOC entry 417 (class 1259 OID 981253)
-- Name: webauthn_credentials; Type: TABLE; Schema: auth; Owner: -
--

CREATE TABLE auth.webauthn_credentials (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    credential_id bytea NOT NULL,
    public_key bytea NOT NULL,
    attestation_type text DEFAULT ''::text NOT NULL,
    aaguid uuid,
    sign_count bigint DEFAULT 0 NOT NULL,
    transports jsonb DEFAULT '[]'::jsonb NOT NULL,
    backup_eligible boolean DEFAULT false NOT NULL,
    backed_up boolean DEFAULT false NOT NULL,
    friendly_name text DEFAULT ''::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    last_used_at timestamp with time zone
);


--
-- TOC entry 412 (class 1259 OID 424712)
-- Name: answers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.answers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    response_id uuid,
    question_id uuid,
    text_value text,
    numeric_value numeric,
    array_value jsonb,
    created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);


--
-- TOC entry 402 (class 1259 OID 127899)
-- Name: comments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.comments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    ride_id uuid,
    user_id uuid,
    comment text,
    user_name text DEFAULT 'unknown'::text
);


--
-- TOC entry 5418 (class 0 OID 0)
-- Dependencies: 402
-- Name: TABLE comments; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.comments IS 'store all comments for a given ride created by a given user';


--
-- TOC entry 388 (class 1259 OID 29857)
-- Name: follows; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.follows (
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    user_being_followed uuid DEFAULT gen_random_uuid(),
    follows_user uuid DEFAULT gen_random_uuid(),
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- TOC entry 5419 (class 0 OID 0)
-- Dependencies: 388
-- Name: TABLE follows; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.follows IS 'Table showing who is following who';


--
-- TOC entry 389 (class 1259 OID 29915)
-- Name: likes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.likes (
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    liked_by uuid,
    ride_id uuid,
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- TOC entry 5420 (class 0 OID 0)
-- Dependencies: 389
-- Name: TABLE likes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.likes IS 'contains all the likes made by users to posts';


--
-- TOC entry 408 (class 1259 OID 418937)
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    type text NOT NULL,
    title text NOT NULL,
    body text NOT NULL,
    data_json jsonb,
    read_status boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 411 (class 1259 OID 424698)
-- Name: questionnaire_responses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.questionnaire_responses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    questionnaire_id uuid,
    waitlist_id uuid,
    created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);


--
-- TOC entry 413 (class 1259 OID 426949)
-- Name: questionnaire_sends; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.questionnaire_sends (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    questionnaire_id uuid,
    waitlist_id uuid,
    created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);


--
-- TOC entry 409 (class 1259 OID 424672)
-- Name: questionnaires; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.questionnaires (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title text NOT NULL,
    description text,
    active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);


--
-- TOC entry 410 (class 1259 OID 424682)
-- Name: questions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.questions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    questionnaire_id uuid,
    type text NOT NULL,
    prompt text NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb,
    order_index integer NOT NULL,
    created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
    CONSTRAINT questions_type_check CHECK ((type = ANY (ARRAY['text'::text, 'multiple_choice'::text, 'slider'::text, 'image'::text])))
);


--
-- TOC entry 387 (class 1259 OID 17685)
-- Name: ride; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ride (
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    user_id uuid,
    description text,
    location text,
    distance smallint,
    top_speed smallint,
    likes smallint,
    title text,
    is_public boolean DEFAULT false,
    started_at timestamp with time zone,
    ended_at timestamp with time zone,
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    images text[],
    geom public.geometry(LineString,4326),
    geom_z10 public.geometry(LineString,4326),
    geom_z14 public.geometry(LineString,4326),
    geom_geog public.geography,
    total_airtime double precision DEFAULT 0,
    time_riding_down double precision DEFAULT 0,
    time_riding_up double precision DEFAULT 0,
    moving_time double precision DEFAULT 0,
    still_time double precision DEFAULT 0,
    average_heart_rate double precision DEFAULT 0,
    active_energy_burned double precision DEFAULT 0,
    max_heart_rate double precision DEFAULT 0
);


--
-- TOC entry 5421 (class 0 OID 0)
-- Dependencies: 387
-- Name: COLUMN ride.started_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride.started_at IS 'hen the user pressed record';


--
-- TOC entry 5422 (class 0 OID 0)
-- Dependencies: 387
-- Name: COLUMN ride.ended_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride.ended_at IS 'when teh user pressed STOP';


--
-- TOC entry 5423 (class 0 OID 0)
-- Dependencies: 387
-- Name: COLUMN ride.images; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride.images IS 'contains uris for all the images associated with a ride';


--
-- TOC entry 390 (class 1259 OID 29938)
-- Name: ride_data; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ride_data (
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    "timestamp" timestamp with time zone,
    latitude double precision,
    longitude double precision,
    altitude double precision,
    altitude_accuracy double precision,
    heading real,
    speed real,
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    ride_id uuid,
    true_heading double precision DEFAULT '-1'::double precision,
    heading_accuracy double precision,
    acceleration_x double precision DEFAULT '-1'::double precision,
    acceleration_y double precision DEFAULT '-1'::double precision,
    acceleration_z double precision DEFAULT '-1'::double precision,
    horizontal_accuracy double precision DEFAULT '-1'::double precision,
    vertical_accuracy double precision DEFAULT '-1'::double precision,
    accuracy double precision DEFAULT '-1'::double precision,
    heart_rate double precision
);


--
-- TOC entry 5424 (class 0 OID 0)
-- Dependencies: 390
-- Name: TABLE ride_data; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.ride_data IS 'GPS points of the ride';


--
-- TOC entry 5425 (class 0 OID 0)
-- Dependencies: 390
-- Name: COLUMN ride_data.altitude_accuracy; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride_data.altitude_accuracy IS 'gps accuracy in meters';


--
-- TOC entry 5426 (class 0 OID 0)
-- Dependencies: 390
-- Name: COLUMN ride_data.heading; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride_data.heading IS 'heading in degrees';


--
-- TOC entry 5427 (class 0 OID 0)
-- Dependencies: 390
-- Name: COLUMN ride_data.speed; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride_data.speed IS 'speed in m/s';


--
-- TOC entry 5428 (class 0 OID 0)
-- Dependencies: 390
-- Name: COLUMN ride_data.true_heading; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride_data.true_heading IS 'magnetic compass heading 0->360 degrees';


--
-- TOC entry 5429 (class 0 OID 0)
-- Dependencies: 390
-- Name: COLUMN ride_data.heading_accuracy; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride_data.heading_accuracy IS 'compass accuracy in degrees, ie +-15 degrees';


--
-- TOC entry 5430 (class 0 OID 0)
-- Dependencies: 390
-- Name: COLUMN ride_data.acceleration_x; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride_data.acceleration_x IS 'acceleration in x axis m/s**2';


--
-- TOC entry 5431 (class 0 OID 0)
-- Dependencies: 390
-- Name: COLUMN ride_data.acceleration_y; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride_data.acceleration_y IS 'acceleration on y axis m/s**2';


--
-- TOC entry 5432 (class 0 OID 0)
-- Dependencies: 390
-- Name: COLUMN ride_data.acceleration_z; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride_data.acceleration_z IS 'acceleration on z axis m/s**2';


--
-- TOC entry 5433 (class 0 OID 0)
-- Dependencies: 390
-- Name: COLUMN ride_data.horizontal_accuracy; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride_data.horizontal_accuracy IS 'measures the gps accuracy on the x-y plane in meters (for instance 20 meters accuracy)';


--
-- TOC entry 5434 (class 0 OID 0)
-- Dependencies: 390
-- Name: COLUMN ride_data.vertical_accuracy; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride_data.vertical_accuracy IS 'measures the gps altitude precision in meters';


--
-- TOC entry 5435 (class 0 OID 0)
-- Dependencies: 390
-- Name: COLUMN ride_data.accuracy; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.ride_data.accuracy IS 'hinestly dont knwo what this accuracy entails';


--
-- TOC entry 392 (class 1259 OID 61040)
-- Name: rides_at_trails; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rides_at_trails (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    ride_id uuid DEFAULT gen_random_uuid(),
    trail_id uuid DEFAULT gen_random_uuid()
);


--
-- TOC entry 5436 (class 0 OID 0)
-- Dependencies: 392
-- Name: TABLE rides_at_trails; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.rides_at_trails IS 'maps ride to trails, allowing one ride to take place over multiple trails';


--
-- TOC entry 415 (class 1259 OID 966705)
-- Name: trail_images; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trail_images (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    trail_id uuid NOT NULL,
    user_id uuid,
    image_url text NOT NULL,
    created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);


--
-- TOC entry 5437 (class 0 OID 0)
-- Dependencies: 415
-- Name: TABLE trail_images; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.trail_images IS 'Stores images uploaded by users for a trail';


--
-- TOC entry 414 (class 1259 OID 966683)
-- Name: trail_reviews; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trail_reviews (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    trail_id uuid NOT NULL,
    user_id uuid,
    rating smallint,
    difficulty text,
    created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
    flowiness smallint,
    roughness smallint,
    speedyness smallint,
    has_jumps boolean,
    crowdiness smallint,
    review text
);


--
-- TOC entry 5438 (class 0 OID 0)
-- Dependencies: 414
-- Name: TABLE trail_reviews; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.trail_reviews IS 'Stores ratings and difficulty votes for trails by users';


--
-- TOC entry 391 (class 1259 OID 61004)
-- Name: trails; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trails (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    name text DEFAULT ''::text,
    description text DEFAULT ''::text,
    style text,
    coordinates jsonb,
    created_by uuid,
    geom public.geometry(LineString,4326),
    geom_z10 public.geometry(LineString,4326),
    geom_z14 public.geometry(LineString,4326),
    ride_count integer DEFAULT 0,
    ridden_by uuid[] DEFAULT '{}'::uuid[],
    geom_geog public.geography,
    image_urls text[] DEFAULT '{}'::text[],
    average_rating double precision,
    average_difficulty double precision,
    average_flowiness double precision,
    average_roughness double precision,
    average_speedyness double precision,
    average_crowdiness double precision,
    has_jumps boolean
);


--
-- TOC entry 5439 (class 0 OID 0)
-- Dependencies: 391
-- Name: TABLE trails; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.trails IS 'contains gps data of all named trails available for the app';


--
-- TOC entry 407 (class 1259 OID 418920)
-- Name: user_push_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_push_tokens (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    token text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    user_email text NOT NULL
);


--
-- TOC entry 376 (class 1259 OID 17343)
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    firstname text,
    lastname text,
    email text,
    nationality text,
    profile_image_url text,
    bio text,
    location text,
    apple_sub text,
    fullname text GENERATED ALWAYS AS (lower(TRIM(BOTH FROM ((firstname || ' '::text) || lastname)))) STORED,
    cover_image_url text,
    unit_system text DEFAULT 'metric'::text,
    total_rides integer DEFAULT 0,
    yearly_rides integer DEFAULT 0
);


--
-- TOC entry 5440 (class 0 OID 0)
-- Dependencies: 376
-- Name: TABLE users; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.users IS 'contains the profile info for each user';


--
-- TOC entry 406 (class 1259 OID 400631)
-- Name: waitlist; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.waitlist (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    email text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    phone text,
    has_received_welcome_email boolean DEFAULT false
);


--
-- TOC entry 377 (class 1259 OID 17349)
-- Name: messages; Type: TABLE; Schema: realtime; Owner: -
--

CREATE TABLE realtime.messages (
    topic text NOT NULL,
    extension text NOT NULL,
    payload jsonb,
    event text,
    private boolean DEFAULT false,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    inserted_at timestamp without time zone DEFAULT now() NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL
)
PARTITION BY RANGE (inserted_at);


--
-- TOC entry 378 (class 1259 OID 17356)
-- Name: schema_migrations; Type: TABLE; Schema: realtime; Owner: -
--

CREATE TABLE realtime.schema_migrations (
    version bigint NOT NULL,
    inserted_at timestamp(0) without time zone
);


--
-- TOC entry 379 (class 1259 OID 17359)
-- Name: subscription; Type: TABLE; Schema: realtime; Owner: -
--

CREATE TABLE realtime.subscription (
    id bigint NOT NULL,
    subscription_id uuid NOT NULL,
    entity regclass NOT NULL,
    filters realtime.user_defined_filter[] DEFAULT '{}'::realtime.user_defined_filter[] NOT NULL,
    claims jsonb NOT NULL,
    claims_role regrole GENERATED ALWAYS AS (realtime.to_regrole((claims ->> 'role'::text))) STORED NOT NULL,
    created_at timestamp without time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
    action_filter text DEFAULT '*'::text,
    CONSTRAINT subscription_action_filter_check CHECK ((action_filter = ANY (ARRAY['*'::text, 'INSERT'::text, 'UPDATE'::text, 'DELETE'::text])))
);


--
-- TOC entry 380 (class 1259 OID 17367)
-- Name: subscription_id_seq; Type: SEQUENCE; Schema: realtime; Owner: -
--

ALTER TABLE realtime.subscription ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME realtime.subscription_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 381 (class 1259 OID 17368)
-- Name: buckets; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.buckets (
    id text NOT NULL,
    name text NOT NULL,
    owner uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    public boolean DEFAULT false,
    avif_autodetection boolean DEFAULT false,
    file_size_limit bigint,
    allowed_mime_types text[],
    owner_id text,
    type storage.buckettype DEFAULT 'STANDARD'::storage.buckettype NOT NULL
);


--
-- TOC entry 5441 (class 0 OID 0)
-- Dependencies: 381
-- Name: COLUMN buckets.owner; Type: COMMENT; Schema: storage; Owner: -
--

COMMENT ON COLUMN storage.buckets.owner IS 'Field is deprecated, use owner_id instead';


--
-- TOC entry 393 (class 1259 OID 62344)
-- Name: buckets_analytics; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.buckets_analytics (
    name text NOT NULL,
    type storage.buckettype DEFAULT 'ANALYTICS'::storage.buckettype NOT NULL,
    format text DEFAULT 'ICEBERG'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    deleted_at timestamp with time zone
);


--
-- TOC entry 403 (class 1259 OID 144679)
-- Name: buckets_vectors; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.buckets_vectors (
    id text NOT NULL,
    type storage.buckettype DEFAULT 'VECTOR'::storage.buckettype NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 382 (class 1259 OID 17377)
-- Name: migrations; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.migrations (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    hash character varying(40) NOT NULL,
    executed_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


--
-- TOC entry 383 (class 1259 OID 17381)
-- Name: objects; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.objects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    bucket_id text,
    name text,
    owner uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    last_accessed_at timestamp with time zone DEFAULT now(),
    metadata jsonb,
    path_tokens text[] GENERATED ALWAYS AS (string_to_array(name, '/'::text)) STORED,
    version text,
    owner_id text,
    user_metadata jsonb
);


--
-- TOC entry 5442 (class 0 OID 0)
-- Dependencies: 383
-- Name: COLUMN objects.owner; Type: COMMENT; Schema: storage; Owner: -
--

COMMENT ON COLUMN storage.objects.owner IS 'Field is deprecated, use owner_id instead';


--
-- TOC entry 384 (class 1259 OID 17391)
-- Name: s3_multipart_uploads; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.s3_multipart_uploads (
    id text NOT NULL,
    in_progress_size bigint DEFAULT 0 NOT NULL,
    upload_signature text NOT NULL,
    bucket_id text NOT NULL,
    key text NOT NULL COLLATE pg_catalog."C",
    version text NOT NULL,
    owner_id text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    user_metadata jsonb,
    metadata jsonb
);


--
-- TOC entry 385 (class 1259 OID 17398)
-- Name: s3_multipart_uploads_parts; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.s3_multipart_uploads_parts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    upload_id text NOT NULL,
    size bigint DEFAULT 0 NOT NULL,
    part_number integer NOT NULL,
    bucket_id text NOT NULL,
    key text NOT NULL COLLATE pg_catalog."C",
    etag text NOT NULL,
    owner_id text,
    version text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 404 (class 1259 OID 144689)
-- Name: vector_indexes; Type: TABLE; Schema: storage; Owner: -
--

CREATE TABLE storage.vector_indexes (
    id text DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL COLLATE pg_catalog."C",
    bucket_id text NOT NULL,
    data_type text NOT NULL,
    dimension integer NOT NULL,
    distance_metric text NOT NULL,
    metadata_configuration jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 4717 (class 2604 OID 17406)
-- Name: refresh_tokens id; Type: DEFAULT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.refresh_tokens ALTER COLUMN id SET DEFAULT nextval('auth.refresh_tokens_id_seq'::regclass);


--
-- TOC entry 4928 (class 2606 OID 17408)
-- Name: mfa_amr_claims amr_id_pk; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_amr_claims
    ADD CONSTRAINT amr_id_pk PRIMARY KEY (id);


--
-- TOC entry 4912 (class 2606 OID 17410)
-- Name: audit_log_entries audit_log_entries_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.audit_log_entries
    ADD CONSTRAINT audit_log_entries_pkey PRIMARY KEY (id);


--
-- TOC entry 5125 (class 2606 OID 971194)
-- Name: custom_oauth_providers custom_oauth_providers_identifier_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.custom_oauth_providers
    ADD CONSTRAINT custom_oauth_providers_identifier_key UNIQUE (identifier);


--
-- TOC entry 5127 (class 2606 OID 971192)
-- Name: custom_oauth_providers custom_oauth_providers_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.custom_oauth_providers
    ADD CONSTRAINT custom_oauth_providers_pkey PRIMARY KEY (id);


--
-- TOC entry 4916 (class 2606 OID 17412)
-- Name: flow_state flow_state_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.flow_state
    ADD CONSTRAINT flow_state_pkey PRIMARY KEY (id);


--
-- TOC entry 4921 (class 2606 OID 17414)
-- Name: identities identities_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.identities
    ADD CONSTRAINT identities_pkey PRIMARY KEY (id);


--
-- TOC entry 4923 (class 2606 OID 17416)
-- Name: identities identities_provider_id_provider_unique; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.identities
    ADD CONSTRAINT identities_provider_id_provider_unique UNIQUE (provider_id, provider);


--
-- TOC entry 4926 (class 2606 OID 17418)
-- Name: instances instances_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.instances
    ADD CONSTRAINT instances_pkey PRIMARY KEY (id);


--
-- TOC entry 4930 (class 2606 OID 17420)
-- Name: mfa_amr_claims mfa_amr_claims_session_id_authentication_method_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_amr_claims
    ADD CONSTRAINT mfa_amr_claims_session_id_authentication_method_pkey UNIQUE (session_id, authentication_method);


--
-- TOC entry 4933 (class 2606 OID 17422)
-- Name: mfa_challenges mfa_challenges_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_challenges
    ADD CONSTRAINT mfa_challenges_pkey PRIMARY KEY (id);


--
-- TOC entry 4936 (class 2606 OID 17424)
-- Name: mfa_factors mfa_factors_last_challenged_at_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_factors
    ADD CONSTRAINT mfa_factors_last_challenged_at_key UNIQUE (last_challenged_at);


--
-- TOC entry 4938 (class 2606 OID 17426)
-- Name: mfa_factors mfa_factors_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_factors
    ADD CONSTRAINT mfa_factors_pkey PRIMARY KEY (id);


--
-- TOC entry 5067 (class 2606 OID 117340)
-- Name: oauth_authorizations oauth_authorizations_authorization_code_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_authorizations
    ADD CONSTRAINT oauth_authorizations_authorization_code_key UNIQUE (authorization_code);


--
-- TOC entry 5069 (class 2606 OID 117338)
-- Name: oauth_authorizations oauth_authorizations_authorization_id_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_authorizations
    ADD CONSTRAINT oauth_authorizations_authorization_id_key UNIQUE (authorization_id);


--
-- TOC entry 5071 (class 2606 OID 117336)
-- Name: oauth_authorizations oauth_authorizations_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_authorizations
    ADD CONSTRAINT oauth_authorizations_pkey PRIMARY KEY (id);


--
-- TOC entry 5088 (class 2606 OID 163042)
-- Name: oauth_client_states oauth_client_states_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_client_states
    ADD CONSTRAINT oauth_client_states_pkey PRIMARY KEY (id);


--
-- TOC entry 5062 (class 2606 OID 64578)
-- Name: oauth_clients oauth_clients_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_clients
    ADD CONSTRAINT oauth_clients_pkey PRIMARY KEY (id);


--
-- TOC entry 5075 (class 2606 OID 117362)
-- Name: oauth_consents oauth_consents_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_consents
    ADD CONSTRAINT oauth_consents_pkey PRIMARY KEY (id);


--
-- TOC entry 5077 (class 2606 OID 117364)
-- Name: oauth_consents oauth_consents_user_client_unique; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_consents
    ADD CONSTRAINT oauth_consents_user_client_unique UNIQUE (user_id, client_id);


--
-- TOC entry 4943 (class 2606 OID 17428)
-- Name: one_time_tokens one_time_tokens_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.one_time_tokens
    ADD CONSTRAINT one_time_tokens_pkey PRIMARY KEY (id);


--
-- TOC entry 4951 (class 2606 OID 17430)
-- Name: refresh_tokens refresh_tokens_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.refresh_tokens
    ADD CONSTRAINT refresh_tokens_pkey PRIMARY KEY (id);


--
-- TOC entry 4954 (class 2606 OID 17432)
-- Name: refresh_tokens refresh_tokens_token_unique; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.refresh_tokens
    ADD CONSTRAINT refresh_tokens_token_unique UNIQUE (token);


--
-- TOC entry 4957 (class 2606 OID 17434)
-- Name: saml_providers saml_providers_entity_id_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_providers
    ADD CONSTRAINT saml_providers_entity_id_key UNIQUE (entity_id);


--
-- TOC entry 4959 (class 2606 OID 17436)
-- Name: saml_providers saml_providers_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_providers
    ADD CONSTRAINT saml_providers_pkey PRIMARY KEY (id);


--
-- TOC entry 4964 (class 2606 OID 17438)
-- Name: saml_relay_states saml_relay_states_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_relay_states
    ADD CONSTRAINT saml_relay_states_pkey PRIMARY KEY (id);


--
-- TOC entry 4967 (class 2606 OID 17440)
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- TOC entry 4971 (class 2606 OID 17442)
-- Name: sessions sessions_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sessions
    ADD CONSTRAINT sessions_pkey PRIMARY KEY (id);


--
-- TOC entry 4976 (class 2606 OID 17444)
-- Name: sso_domains sso_domains_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sso_domains
    ADD CONSTRAINT sso_domains_pkey PRIMARY KEY (id);


--
-- TOC entry 4979 (class 2606 OID 17446)
-- Name: sso_providers sso_providers_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sso_providers
    ADD CONSTRAINT sso_providers_pkey PRIMARY KEY (id);


--
-- TOC entry 4992 (class 2606 OID 17448)
-- Name: users users_phone_key; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.users
    ADD CONSTRAINT users_phone_key UNIQUE (phone);


--
-- TOC entry 4994 (class 2606 OID 17450)
-- Name: users users_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- TOC entry 5135 (class 2606 OID 981285)
-- Name: webauthn_challenges webauthn_challenges_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.webauthn_challenges
    ADD CONSTRAINT webauthn_challenges_pkey PRIMARY KEY (id);


--
-- TOC entry 5131 (class 2606 OID 981268)
-- Name: webauthn_credentials webauthn_credentials_pkey; Type: CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.webauthn_credentials
    ADD CONSTRAINT webauthn_credentials_pkey PRIMARY KEY (id);


--
-- TOC entry 5108 (class 2606 OID 424720)
-- Name: answers answers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answers
    ADD CONSTRAINT answers_pkey PRIMARY KEY (id);


--
-- TOC entry 5080 (class 2606 OID 127910)
-- Name: comments comments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comments
    ADD CONSTRAINT comments_pkey PRIMARY KEY (id);


--
-- TOC entry 5037 (class 2606 OID 169919)
-- Name: follows follows_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.follows
    ADD CONSTRAINT follows_id_key UNIQUE (id);


--
-- TOC entry 5039 (class 2606 OID 169917)
-- Name: follows follows_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.follows
    ADD CONSTRAINT follows_pkey PRIMARY KEY (id);


--
-- TOC entry 5041 (class 2606 OID 420189)
-- Name: likes likes_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.likes
    ADD CONSTRAINT likes_id_key UNIQUE (id);


--
-- TOC entry 5043 (class 2606 OID 420191)
-- Name: likes likes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.likes
    ADD CONSTRAINT likes_pkey PRIMARY KEY (id);


--
-- TOC entry 5098 (class 2606 OID 418946)
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- TOC entry 5104 (class 2606 OID 424704)
-- Name: questionnaire_responses questionnaire_responses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questionnaire_responses
    ADD CONSTRAINT questionnaire_responses_pkey PRIMARY KEY (id);


--
-- TOC entry 5106 (class 2606 OID 424706)
-- Name: questionnaire_responses questionnaire_responses_questionnaire_id_waitlist_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questionnaire_responses
    ADD CONSTRAINT questionnaire_responses_questionnaire_id_waitlist_id_key UNIQUE (questionnaire_id, waitlist_id);


--
-- TOC entry 5110 (class 2606 OID 426955)
-- Name: questionnaire_sends questionnaire_sends_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questionnaire_sends
    ADD CONSTRAINT questionnaire_sends_pkey PRIMARY KEY (id);


--
-- TOC entry 5112 (class 2606 OID 426957)
-- Name: questionnaire_sends questionnaire_sends_questionnaire_id_waitlist_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questionnaire_sends
    ADD CONSTRAINT questionnaire_sends_questionnaire_id_waitlist_id_key UNIQUE (questionnaire_id, waitlist_id);


--
-- TOC entry 5100 (class 2606 OID 424681)
-- Name: questionnaires questionnaires_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questionnaires
    ADD CONSTRAINT questionnaires_pkey PRIMARY KEY (id);


--
-- TOC entry 5102 (class 2606 OID 424692)
-- Name: questions questions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questions
    ADD CONSTRAINT questions_pkey PRIMARY KEY (id);


--
-- TOC entry 5045 (class 2606 OID 420170)
-- Name: ride_data ride_data_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride_data
    ADD CONSTRAINT ride_data_pkey PRIMARY KEY (id);


--
-- TOC entry 5029 (class 2606 OID 420156)
-- Name: ride ride_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride
    ADD CONSTRAINT ride_pkey PRIMARY KEY (id);


--
-- TOC entry 5031 (class 2606 OID 420154)
-- Name: ride ride_ride_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride
    ADD CONSTRAINT ride_ride_id_key UNIQUE (id);


--
-- TOC entry 5033 (class 2606 OID 420150)
-- Name: ride ride_ride_id_key1; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride
    ADD CONSTRAINT ride_ride_id_key1 UNIQUE (id);


--
-- TOC entry 5035 (class 2606 OID 420152)
-- Name: ride ride_ride_id_key2; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride
    ADD CONSTRAINT ride_ride_id_key2 UNIQUE (id);


--
-- TOC entry 5056 (class 2606 OID 61063)
-- Name: rides_at_trails rides_at_trails_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides_at_trails
    ADD CONSTRAINT rides_at_trails_pkey PRIMARY KEY (id);


--
-- TOC entry 5120 (class 2606 OID 966713)
-- Name: trail_images trail_images_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trail_images
    ADD CONSTRAINT trail_images_pkey PRIMARY KEY (id);


--
-- TOC entry 5115 (class 2606 OID 966692)
-- Name: trail_reviews trail_reviews_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trail_reviews
    ADD CONSTRAINT trail_reviews_pkey PRIMARY KEY (id);


--
-- TOC entry 5117 (class 2606 OID 966694)
-- Name: trail_reviews trail_reviews_trail_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trail_reviews
    ADD CONSTRAINT trail_reviews_trail_id_user_id_key UNIQUE (trail_id, user_id);


--
-- TOC entry 5054 (class 2606 OID 61019)
-- Name: trails trails_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trails
    ADD CONSTRAINT trails_pkey PRIMARY KEY (id);


--
-- TOC entry 5094 (class 2606 OID 418929)
-- Name: user_push_tokens user_push_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_push_tokens
    ADD CONSTRAINT user_push_tokens_pkey PRIMARY KEY (id);


--
-- TOC entry 5096 (class 2606 OID 418931)
-- Name: user_push_tokens user_push_tokens_token_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_push_tokens
    ADD CONSTRAINT user_push_tokens_token_key UNIQUE (token);


--
-- TOC entry 4997 (class 2606 OID 417019)
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- TOC entry 5090 (class 2606 OID 400639)
-- Name: waitlist waitlist_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.waitlist
    ADD CONSTRAINT waitlist_email_key UNIQUE (email);


--
-- TOC entry 5092 (class 2606 OID 413887)
-- Name: waitlist waitlist_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.waitlist
    ADD CONSTRAINT waitlist_pkey PRIMARY KEY (id);


--
-- TOC entry 5000 (class 2606 OID 17454)
-- Name: messages messages_pkey; Type: CONSTRAINT; Schema: realtime; Owner: -
--

ALTER TABLE ONLY realtime.messages
    ADD CONSTRAINT messages_pkey PRIMARY KEY (id, inserted_at);


--
-- TOC entry 5005 (class 2606 OID 17456)
-- Name: subscription pk_subscription; Type: CONSTRAINT; Schema: realtime; Owner: -
--

ALTER TABLE ONLY realtime.subscription
    ADD CONSTRAINT pk_subscription PRIMARY KEY (id);


--
-- TOC entry 5002 (class 2606 OID 17458)
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: realtime; Owner: -
--

ALTER TABLE ONLY realtime.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- TOC entry 5058 (class 2606 OID 144712)
-- Name: buckets_analytics buckets_analytics_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.buckets_analytics
    ADD CONSTRAINT buckets_analytics_pkey PRIMARY KEY (id);


--
-- TOC entry 5009 (class 2606 OID 17460)
-- Name: buckets buckets_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.buckets
    ADD CONSTRAINT buckets_pkey PRIMARY KEY (id);


--
-- TOC entry 5082 (class 2606 OID 144688)
-- Name: buckets_vectors buckets_vectors_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.buckets_vectors
    ADD CONSTRAINT buckets_vectors_pkey PRIMARY KEY (id);


--
-- TOC entry 5011 (class 2606 OID 17462)
-- Name: migrations migrations_name_key; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.migrations
    ADD CONSTRAINT migrations_name_key UNIQUE (name);


--
-- TOC entry 5013 (class 2606 OID 17464)
-- Name: migrations migrations_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.migrations
    ADD CONSTRAINT migrations_pkey PRIMARY KEY (id);


--
-- TOC entry 5019 (class 2606 OID 17466)
-- Name: objects objects_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.objects
    ADD CONSTRAINT objects_pkey PRIMARY KEY (id);


--
-- TOC entry 5024 (class 2606 OID 17468)
-- Name: s3_multipart_uploads_parts s3_multipart_uploads_parts_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.s3_multipart_uploads_parts
    ADD CONSTRAINT s3_multipart_uploads_parts_pkey PRIMARY KEY (id);


--
-- TOC entry 5022 (class 2606 OID 17470)
-- Name: s3_multipart_uploads s3_multipart_uploads_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.s3_multipart_uploads
    ADD CONSTRAINT s3_multipart_uploads_pkey PRIMARY KEY (id);


--
-- TOC entry 5085 (class 2606 OID 144698)
-- Name: vector_indexes vector_indexes_pkey; Type: CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.vector_indexes
    ADD CONSTRAINT vector_indexes_pkey PRIMARY KEY (id);


--
-- TOC entry 4913 (class 1259 OID 17471)
-- Name: audit_logs_instance_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX audit_logs_instance_id_idx ON auth.audit_log_entries USING btree (instance_id);


--
-- TOC entry 4982 (class 1259 OID 17472)
-- Name: confirmation_token_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX confirmation_token_idx ON auth.users USING btree (confirmation_token) WHERE ((confirmation_token)::text !~ '^[0-9 ]*$'::text);


--
-- TOC entry 5121 (class 1259 OID 971198)
-- Name: custom_oauth_providers_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX custom_oauth_providers_created_at_idx ON auth.custom_oauth_providers USING btree (created_at);


--
-- TOC entry 5122 (class 1259 OID 971197)
-- Name: custom_oauth_providers_enabled_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX custom_oauth_providers_enabled_idx ON auth.custom_oauth_providers USING btree (enabled);


--
-- TOC entry 5123 (class 1259 OID 971195)
-- Name: custom_oauth_providers_identifier_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX custom_oauth_providers_identifier_idx ON auth.custom_oauth_providers USING btree (identifier);


--
-- TOC entry 5128 (class 1259 OID 971196)
-- Name: custom_oauth_providers_provider_type_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX custom_oauth_providers_provider_type_idx ON auth.custom_oauth_providers USING btree (provider_type);


--
-- TOC entry 4983 (class 1259 OID 17473)
-- Name: email_change_token_current_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX email_change_token_current_idx ON auth.users USING btree (email_change_token_current) WHERE ((email_change_token_current)::text !~ '^[0-9 ]*$'::text);


--
-- TOC entry 4984 (class 1259 OID 17474)
-- Name: email_change_token_new_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX email_change_token_new_idx ON auth.users USING btree (email_change_token_new) WHERE ((email_change_token_new)::text !~ '^[0-9 ]*$'::text);


--
-- TOC entry 4934 (class 1259 OID 17475)
-- Name: factor_id_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX factor_id_created_at_idx ON auth.mfa_factors USING btree (user_id, created_at);


--
-- TOC entry 4914 (class 1259 OID 17476)
-- Name: flow_state_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX flow_state_created_at_idx ON auth.flow_state USING btree (created_at DESC);


--
-- TOC entry 4919 (class 1259 OID 17477)
-- Name: identities_email_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX identities_email_idx ON auth.identities USING btree (email text_pattern_ops);


--
-- TOC entry 5443 (class 0 OID 0)
-- Dependencies: 4919
-- Name: INDEX identities_email_idx; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON INDEX auth.identities_email_idx IS 'Auth: Ensures indexed queries on the email column';


--
-- TOC entry 4924 (class 1259 OID 17478)
-- Name: identities_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX identities_user_id_idx ON auth.identities USING btree (user_id);


--
-- TOC entry 4917 (class 1259 OID 17479)
-- Name: idx_auth_code; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX idx_auth_code ON auth.flow_state USING btree (auth_code);


--
-- TOC entry 5086 (class 1259 OID 163043)
-- Name: idx_oauth_client_states_created_at; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX idx_oauth_client_states_created_at ON auth.oauth_client_states USING btree (created_at);


--
-- TOC entry 4918 (class 1259 OID 17480)
-- Name: idx_user_id_auth_method; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX idx_user_id_auth_method ON auth.flow_state USING btree (user_id, authentication_method);


--
-- TOC entry 4931 (class 1259 OID 17481)
-- Name: mfa_challenge_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX mfa_challenge_created_at_idx ON auth.mfa_challenges USING btree (created_at DESC);


--
-- TOC entry 4939 (class 1259 OID 17482)
-- Name: mfa_factors_user_friendly_name_unique; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX mfa_factors_user_friendly_name_unique ON auth.mfa_factors USING btree (friendly_name, user_id) WHERE (TRIM(BOTH FROM friendly_name) <> ''::text);


--
-- TOC entry 4940 (class 1259 OID 17483)
-- Name: mfa_factors_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX mfa_factors_user_id_idx ON auth.mfa_factors USING btree (user_id);


--
-- TOC entry 5065 (class 1259 OID 117351)
-- Name: oauth_auth_pending_exp_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX oauth_auth_pending_exp_idx ON auth.oauth_authorizations USING btree (expires_at) WHERE (status = 'pending'::auth.oauth_authorization_status);


--
-- TOC entry 5060 (class 1259 OID 64582)
-- Name: oauth_clients_deleted_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX oauth_clients_deleted_at_idx ON auth.oauth_clients USING btree (deleted_at);


--
-- TOC entry 5072 (class 1259 OID 117377)
-- Name: oauth_consents_active_client_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX oauth_consents_active_client_idx ON auth.oauth_consents USING btree (client_id) WHERE (revoked_at IS NULL);


--
-- TOC entry 5073 (class 1259 OID 117375)
-- Name: oauth_consents_active_user_client_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX oauth_consents_active_user_client_idx ON auth.oauth_consents USING btree (user_id, client_id) WHERE (revoked_at IS NULL);


--
-- TOC entry 5078 (class 1259 OID 117376)
-- Name: oauth_consents_user_order_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX oauth_consents_user_order_idx ON auth.oauth_consents USING btree (user_id, granted_at DESC);


--
-- TOC entry 4944 (class 1259 OID 17484)
-- Name: one_time_tokens_relates_to_hash_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX one_time_tokens_relates_to_hash_idx ON auth.one_time_tokens USING hash (relates_to);


--
-- TOC entry 4945 (class 1259 OID 17485)
-- Name: one_time_tokens_token_hash_hash_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX one_time_tokens_token_hash_hash_idx ON auth.one_time_tokens USING hash (token_hash);


--
-- TOC entry 4946 (class 1259 OID 17486)
-- Name: one_time_tokens_user_id_token_type_key; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX one_time_tokens_user_id_token_type_key ON auth.one_time_tokens USING btree (user_id, token_type);


--
-- TOC entry 4985 (class 1259 OID 17487)
-- Name: reauthentication_token_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX reauthentication_token_idx ON auth.users USING btree (reauthentication_token) WHERE ((reauthentication_token)::text !~ '^[0-9 ]*$'::text);


--
-- TOC entry 4986 (class 1259 OID 17488)
-- Name: recovery_token_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX recovery_token_idx ON auth.users USING btree (recovery_token) WHERE ((recovery_token)::text !~ '^[0-9 ]*$'::text);


--
-- TOC entry 4947 (class 1259 OID 17489)
-- Name: refresh_tokens_instance_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX refresh_tokens_instance_id_idx ON auth.refresh_tokens USING btree (instance_id);


--
-- TOC entry 4948 (class 1259 OID 17490)
-- Name: refresh_tokens_instance_id_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX refresh_tokens_instance_id_user_id_idx ON auth.refresh_tokens USING btree (instance_id, user_id);


--
-- TOC entry 4949 (class 1259 OID 17491)
-- Name: refresh_tokens_parent_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX refresh_tokens_parent_idx ON auth.refresh_tokens USING btree (parent);


--
-- TOC entry 4952 (class 1259 OID 17492)
-- Name: refresh_tokens_session_id_revoked_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX refresh_tokens_session_id_revoked_idx ON auth.refresh_tokens USING btree (session_id, revoked);


--
-- TOC entry 4955 (class 1259 OID 17493)
-- Name: refresh_tokens_updated_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX refresh_tokens_updated_at_idx ON auth.refresh_tokens USING btree (updated_at DESC);


--
-- TOC entry 4960 (class 1259 OID 17494)
-- Name: saml_providers_sso_provider_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX saml_providers_sso_provider_id_idx ON auth.saml_providers USING btree (sso_provider_id);


--
-- TOC entry 4961 (class 1259 OID 17495)
-- Name: saml_relay_states_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX saml_relay_states_created_at_idx ON auth.saml_relay_states USING btree (created_at DESC);


--
-- TOC entry 4962 (class 1259 OID 17496)
-- Name: saml_relay_states_for_email_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX saml_relay_states_for_email_idx ON auth.saml_relay_states USING btree (for_email);


--
-- TOC entry 4965 (class 1259 OID 17497)
-- Name: saml_relay_states_sso_provider_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX saml_relay_states_sso_provider_id_idx ON auth.saml_relay_states USING btree (sso_provider_id);


--
-- TOC entry 4968 (class 1259 OID 17498)
-- Name: sessions_not_after_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX sessions_not_after_idx ON auth.sessions USING btree (not_after DESC);


--
-- TOC entry 4969 (class 1259 OID 117389)
-- Name: sessions_oauth_client_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX sessions_oauth_client_id_idx ON auth.sessions USING btree (oauth_client_id);


--
-- TOC entry 4972 (class 1259 OID 17499)
-- Name: sessions_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX sessions_user_id_idx ON auth.sessions USING btree (user_id);


--
-- TOC entry 4974 (class 1259 OID 17500)
-- Name: sso_domains_domain_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX sso_domains_domain_idx ON auth.sso_domains USING btree (lower(domain));


--
-- TOC entry 4977 (class 1259 OID 17501)
-- Name: sso_domains_sso_provider_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX sso_domains_sso_provider_id_idx ON auth.sso_domains USING btree (sso_provider_id);


--
-- TOC entry 4980 (class 1259 OID 17502)
-- Name: sso_providers_resource_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX sso_providers_resource_id_idx ON auth.sso_providers USING btree (lower(resource_id));


--
-- TOC entry 4981 (class 1259 OID 56539)
-- Name: sso_providers_resource_id_pattern_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX sso_providers_resource_id_pattern_idx ON auth.sso_providers USING btree (resource_id text_pattern_ops);


--
-- TOC entry 4941 (class 1259 OID 17503)
-- Name: unique_phone_factor_per_user; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX unique_phone_factor_per_user ON auth.mfa_factors USING btree (user_id, phone);


--
-- TOC entry 4973 (class 1259 OID 17504)
-- Name: user_id_created_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX user_id_created_at_idx ON auth.sessions USING btree (user_id, created_at);


--
-- TOC entry 4987 (class 1259 OID 17505)
-- Name: users_email_partial_key; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX users_email_partial_key ON auth.users USING btree (email) WHERE (is_sso_user = false);


--
-- TOC entry 5444 (class 0 OID 0)
-- Dependencies: 4987
-- Name: INDEX users_email_partial_key; Type: COMMENT; Schema: auth; Owner: -
--

COMMENT ON INDEX auth.users_email_partial_key IS 'Auth: A partial unique index that applies only when is_sso_user is false';


--
-- TOC entry 4988 (class 1259 OID 17506)
-- Name: users_instance_id_email_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX users_instance_id_email_idx ON auth.users USING btree (instance_id, lower((email)::text));


--
-- TOC entry 4989 (class 1259 OID 17507)
-- Name: users_instance_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX users_instance_id_idx ON auth.users USING btree (instance_id);


--
-- TOC entry 4990 (class 1259 OID 17508)
-- Name: users_is_anonymous_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX users_is_anonymous_idx ON auth.users USING btree (is_anonymous);


--
-- TOC entry 5133 (class 1259 OID 981292)
-- Name: webauthn_challenges_expires_at_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX webauthn_challenges_expires_at_idx ON auth.webauthn_challenges USING btree (expires_at);


--
-- TOC entry 5136 (class 1259 OID 981291)
-- Name: webauthn_challenges_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX webauthn_challenges_user_id_idx ON auth.webauthn_challenges USING btree (user_id);


--
-- TOC entry 5129 (class 1259 OID 981274)
-- Name: webauthn_credentials_credential_id_key; Type: INDEX; Schema: auth; Owner: -
--

CREATE UNIQUE INDEX webauthn_credentials_credential_id_key ON auth.webauthn_credentials USING btree (credential_id);


--
-- TOC entry 5132 (class 1259 OID 981275)
-- Name: webauthn_credentials_user_id_idx; Type: INDEX; Schema: auth; Owner: -
--

CREATE INDEX webauthn_credentials_user_id_idx ON auth.webauthn_credentials USING btree (user_id);


--
-- TOC entry 5025 (class 1259 OID 786269)
-- Name: idx_ride_geom_geog; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ride_geom_geog ON public.ride USING gist (geom_geog);


--
-- TOC entry 5026 (class 1259 OID 391739)
-- Name: idx_ride_geom_z10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ride_geom_z10 ON public.ride USING gist (geom_z10);


--
-- TOC entry 5027 (class 1259 OID 391740)
-- Name: idx_ride_geom_z14; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ride_geom_z14 ON public.ride USING gist (geom_z14);


--
-- TOC entry 5118 (class 1259 OID 966727)
-- Name: idx_trail_images_trail_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_trail_images_trail_id ON public.trail_images USING btree (trail_id);


--
-- TOC entry 5113 (class 1259 OID 966726)
-- Name: idx_trail_reviews_trail_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_trail_reviews_trail_id ON public.trail_reviews USING btree (trail_id);


--
-- TOC entry 5046 (class 1259 OID 381719)
-- Name: idx_trails_geom; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_trails_geom ON public.trails USING gist (geom);


--
-- TOC entry 5047 (class 1259 OID 70969)
-- Name: idx_trails_geom_gist; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_trails_geom_gist ON public.trails USING gist (geom);


--
-- TOC entry 5048 (class 1259 OID 336810)
-- Name: idx_trails_geom_z10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_trails_geom_z10 ON public.trails USING gist (geom_z10);


--
-- TOC entry 5049 (class 1259 OID 336811)
-- Name: idx_trails_geom_z14; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_trails_geom_z14 ON public.trails USING gist (geom_z14);


--
-- TOC entry 5050 (class 1259 OID 70971)
-- Name: idx_trails_style; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_trails_style ON public.trails USING btree (style);


--
-- TOC entry 4995 (class 1259 OID 169910)
-- Name: idx_users_fullname; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_fullname ON public.users USING gin (fullname public.gin_trgm_ops);


--
-- TOC entry 5051 (class 1259 OID 966666)
-- Name: trails_geom_geog_gix; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX trails_geom_geog_gix ON public.trails USING gist (geom_geog);


--
-- TOC entry 5052 (class 1259 OID 975623)
-- Name: trails_geom_gist; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX trails_geom_gist ON public.trails USING gist (geom);


--
-- TOC entry 5003 (class 1259 OID 17509)
-- Name: ix_realtime_subscription_entity; Type: INDEX; Schema: realtime; Owner: -
--

CREATE INDEX ix_realtime_subscription_entity ON realtime.subscription USING btree (entity);


--
-- TOC entry 4998 (class 1259 OID 104535)
-- Name: messages_inserted_at_topic_index; Type: INDEX; Schema: realtime; Owner: -
--

CREATE INDEX messages_inserted_at_topic_index ON ONLY realtime.messages USING btree (inserted_at DESC, topic) WHERE ((extension = 'broadcast'::text) AND (private IS TRUE));


--
-- TOC entry 5006 (class 1259 OID 395061)
-- Name: subscription_subscription_id_entity_filters_action_filter_key; Type: INDEX; Schema: realtime; Owner: -
--

CREATE UNIQUE INDEX subscription_subscription_id_entity_filters_action_filter_key ON realtime.subscription USING btree (subscription_id, entity, filters, action_filter);


--
-- TOC entry 5007 (class 1259 OID 17511)
-- Name: bname; Type: INDEX; Schema: storage; Owner: -
--

CREATE UNIQUE INDEX bname ON storage.buckets USING btree (name);


--
-- TOC entry 5014 (class 1259 OID 17512)
-- Name: bucketid_objname; Type: INDEX; Schema: storage; Owner: -
--

CREATE UNIQUE INDEX bucketid_objname ON storage.objects USING btree (bucket_id, name);


--
-- TOC entry 5059 (class 1259 OID 144713)
-- Name: buckets_analytics_unique_name_idx; Type: INDEX; Schema: storage; Owner: -
--

CREATE UNIQUE INDEX buckets_analytics_unique_name_idx ON storage.buckets_analytics USING btree (name) WHERE (deleted_at IS NULL);


--
-- TOC entry 5020 (class 1259 OID 17513)
-- Name: idx_multipart_uploads_list; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX idx_multipart_uploads_list ON storage.s3_multipart_uploads USING btree (bucket_id, key, created_at);


--
-- TOC entry 5015 (class 1259 OID 17514)
-- Name: idx_objects_bucket_id_name; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX idx_objects_bucket_id_name ON storage.objects USING btree (bucket_id, name COLLATE "C");


--
-- TOC entry 5016 (class 1259 OID 402851)
-- Name: idx_objects_bucket_id_name_lower; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX idx_objects_bucket_id_name_lower ON storage.objects USING btree (bucket_id, lower(name) COLLATE "C");


--
-- TOC entry 5017 (class 1259 OID 17515)
-- Name: name_prefix_search; Type: INDEX; Schema: storage; Owner: -
--

CREATE INDEX name_prefix_search ON storage.objects USING btree (name text_pattern_ops);


--
-- TOC entry 5083 (class 1259 OID 144704)
-- Name: vector_indexes_name_bucket_id_idx; Type: INDEX; Schema: storage; Owner: -
--

CREATE UNIQUE INDEX vector_indexes_name_bucket_id_idx ON storage.vector_indexes USING btree (name, bucket_id);


--
-- TOC entry 5190 (class 2620 OID 420257)
-- Name: rides_at_trails increment_trail_stats_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER increment_trail_stats_trigger AFTER INSERT ON public.rides_at_trails FOR EACH ROW EXECUTE FUNCTION public.increment_trail_stats_fn();


--
-- TOC entry 5188 (class 2620 OID 399524)
-- Name: ride_data ride_data_geometry_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER ride_data_geometry_trigger AFTER INSERT ON public.ride_data FOR EACH ROW EXECUTE FUNCTION public.trigger_build_ride_geometry();


--
-- TOC entry 5187 (class 2620 OID 979044)
-- Name: ride tr_update_user_ride_counts; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tr_update_user_ride_counts AFTER INSERT OR DELETE ON public.ride FOR EACH ROW EXECUTE FUNCTION public.update_user_ride_counts();


--
-- TOC entry 5189 (class 2620 OID 979004)
-- Name: trails trail_geometry_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trail_geometry_trigger BEFORE INSERT OR UPDATE OF coordinates ON public.trails FOR EACH ROW EXECUTE FUNCTION public.sync_trail_geometry();


--
-- TOC entry 5191 (class 2620 OID 976754)
-- Name: trail_reviews trg_recalculate_trail_review_averages; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_recalculate_trail_review_averages AFTER INSERT OR DELETE OR UPDATE ON public.trail_reviews FOR EACH ROW EXECUTE FUNCTION public.recalculate_trail_review_averages();


--
-- TOC entry 5182 (class 2620 OID 17516)
-- Name: subscription tr_check_filters; Type: TRIGGER; Schema: realtime; Owner: -
--

CREATE TRIGGER tr_check_filters BEFORE INSERT OR UPDATE ON realtime.subscription FOR EACH ROW EXECUTE FUNCTION realtime.subscription_check_filters();


--
-- TOC entry 5183 (class 2620 OID 62336)
-- Name: buckets enforce_bucket_name_length_trigger; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER enforce_bucket_name_length_trigger BEFORE INSERT OR UPDATE OF name ON storage.buckets FOR EACH ROW EXECUTE FUNCTION storage.enforce_bucket_name_length();


--
-- TOC entry 5184 (class 2620 OID 402853)
-- Name: buckets protect_buckets_delete; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER protect_buckets_delete BEFORE DELETE ON storage.buckets FOR EACH STATEMENT EXECUTE FUNCTION storage.protect_delete();


--
-- TOC entry 5185 (class 2620 OID 402854)
-- Name: objects protect_objects_delete; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER protect_objects_delete BEFORE DELETE ON storage.objects FOR EACH STATEMENT EXECUTE FUNCTION storage.protect_delete();


--
-- TOC entry 5186 (class 2620 OID 17517)
-- Name: objects update_objects_updated_at; Type: TRIGGER; Schema: storage; Owner: -
--

CREATE TRIGGER update_objects_updated_at BEFORE UPDATE ON storage.objects FOR EACH ROW EXECUTE FUNCTION storage.update_updated_at_column();


--
-- TOC entry 5137 (class 2606 OID 17518)
-- Name: identities identities_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.identities
    ADD CONSTRAINT identities_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 5138 (class 2606 OID 17523)
-- Name: mfa_amr_claims mfa_amr_claims_session_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_amr_claims
    ADD CONSTRAINT mfa_amr_claims_session_id_fkey FOREIGN KEY (session_id) REFERENCES auth.sessions(id) ON DELETE CASCADE;


--
-- TOC entry 5139 (class 2606 OID 17528)
-- Name: mfa_challenges mfa_challenges_auth_factor_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_challenges
    ADD CONSTRAINT mfa_challenges_auth_factor_id_fkey FOREIGN KEY (factor_id) REFERENCES auth.mfa_factors(id) ON DELETE CASCADE;


--
-- TOC entry 5140 (class 2606 OID 17533)
-- Name: mfa_factors mfa_factors_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.mfa_factors
    ADD CONSTRAINT mfa_factors_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 5162 (class 2606 OID 117341)
-- Name: oauth_authorizations oauth_authorizations_client_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_authorizations
    ADD CONSTRAINT oauth_authorizations_client_id_fkey FOREIGN KEY (client_id) REFERENCES auth.oauth_clients(id) ON DELETE CASCADE;


--
-- TOC entry 5163 (class 2606 OID 117346)
-- Name: oauth_authorizations oauth_authorizations_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_authorizations
    ADD CONSTRAINT oauth_authorizations_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 5164 (class 2606 OID 117370)
-- Name: oauth_consents oauth_consents_client_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_consents
    ADD CONSTRAINT oauth_consents_client_id_fkey FOREIGN KEY (client_id) REFERENCES auth.oauth_clients(id) ON DELETE CASCADE;


--
-- TOC entry 5165 (class 2606 OID 117365)
-- Name: oauth_consents oauth_consents_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.oauth_consents
    ADD CONSTRAINT oauth_consents_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 5141 (class 2606 OID 17538)
-- Name: one_time_tokens one_time_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.one_time_tokens
    ADD CONSTRAINT one_time_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 5142 (class 2606 OID 17543)
-- Name: refresh_tokens refresh_tokens_session_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.refresh_tokens
    ADD CONSTRAINT refresh_tokens_session_id_fkey FOREIGN KEY (session_id) REFERENCES auth.sessions(id) ON DELETE CASCADE;


--
-- TOC entry 5143 (class 2606 OID 17548)
-- Name: saml_providers saml_providers_sso_provider_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_providers
    ADD CONSTRAINT saml_providers_sso_provider_id_fkey FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE;


--
-- TOC entry 5144 (class 2606 OID 17553)
-- Name: saml_relay_states saml_relay_states_flow_state_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_relay_states
    ADD CONSTRAINT saml_relay_states_flow_state_id_fkey FOREIGN KEY (flow_state_id) REFERENCES auth.flow_state(id) ON DELETE CASCADE;


--
-- TOC entry 5145 (class 2606 OID 17558)
-- Name: saml_relay_states saml_relay_states_sso_provider_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.saml_relay_states
    ADD CONSTRAINT saml_relay_states_sso_provider_id_fkey FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE;


--
-- TOC entry 5146 (class 2606 OID 117384)
-- Name: sessions sessions_oauth_client_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sessions
    ADD CONSTRAINT sessions_oauth_client_id_fkey FOREIGN KEY (oauth_client_id) REFERENCES auth.oauth_clients(id) ON DELETE CASCADE;


--
-- TOC entry 5147 (class 2606 OID 17563)
-- Name: sessions sessions_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sessions
    ADD CONSTRAINT sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 5148 (class 2606 OID 17568)
-- Name: sso_domains sso_domains_sso_provider_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.sso_domains
    ADD CONSTRAINT sso_domains_sso_provider_id_fkey FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE;


--
-- TOC entry 5181 (class 2606 OID 981286)
-- Name: webauthn_challenges webauthn_challenges_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.webauthn_challenges
    ADD CONSTRAINT webauthn_challenges_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 5180 (class 2606 OID 981269)
-- Name: webauthn_credentials webauthn_credentials_user_id_fkey; Type: FK CONSTRAINT; Schema: auth; Owner: -
--

ALTER TABLE ONLY auth.webauthn_credentials
    ADD CONSTRAINT webauthn_credentials_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 5173 (class 2606 OID 986838)
-- Name: answers answers_question_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answers
    ADD CONSTRAINT answers_question_id_fkey FOREIGN KEY (question_id) REFERENCES public.questions(id);


--
-- TOC entry 5174 (class 2606 OID 986843)
-- Name: answers answers_response_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answers
    ADD CONSTRAINT answers_response_id_fkey FOREIGN KEY (response_id) REFERENCES public.questionnaire_responses(id);


--
-- TOC entry 5166 (class 2606 OID 986850)
-- Name: comments comments_ride_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comments
    ADD CONSTRAINT comments_ride_id_fkey FOREIGN KEY (ride_id) REFERENCES public.ride(id) ON UPDATE CASCADE;


--
-- TOC entry 5167 (class 2606 OID 986953)
-- Name: comments comments_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comments
    ADD CONSTRAINT comments_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5154 (class 2606 OID 986963)
-- Name: follows follows_follows_user_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.follows
    ADD CONSTRAINT follows_follows_user_fkey FOREIGN KEY (follows_user) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5155 (class 2606 OID 986968)
-- Name: follows follows_user_being_followed_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.follows
    ADD CONSTRAINT follows_user_being_followed_fkey FOREIGN KEY (user_being_followed) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5156 (class 2606 OID 986958)
-- Name: likes likes_liked_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.likes
    ADD CONSTRAINT likes_liked_by_fkey FOREIGN KEY (liked_by) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5157 (class 2606 OID 986872)
-- Name: likes likes_ride_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.likes
    ADD CONSTRAINT likes_ride_id_fkey FOREIGN KEY (ride_id) REFERENCES public.ride(id);


--
-- TOC entry 5170 (class 2606 OID 986973)
-- Name: notifications notifications_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5172 (class 2606 OID 424707)
-- Name: questionnaire_responses questionnaire_responses_questionnaire_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questionnaire_responses
    ADD CONSTRAINT questionnaire_responses_questionnaire_id_fkey FOREIGN KEY (questionnaire_id) REFERENCES public.questionnaires(id) ON DELETE CASCADE;


--
-- TOC entry 5175 (class 2606 OID 426958)
-- Name: questionnaire_sends questionnaire_sends_questionnaire_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questionnaire_sends
    ADD CONSTRAINT questionnaire_sends_questionnaire_id_fkey FOREIGN KEY (questionnaire_id) REFERENCES public.questionnaires(id) ON DELETE CASCADE;


--
-- TOC entry 5171 (class 2606 OID 424693)
-- Name: questions questions_questionnaire_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questions
    ADD CONSTRAINT questions_questionnaire_id_fkey FOREIGN KEY (questionnaire_id) REFERENCES public.questionnaires(id) ON DELETE CASCADE;


--
-- TOC entry 5158 (class 2606 OID 986887)
-- Name: ride_data ride_data_ride_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride_data
    ADD CONSTRAINT ride_data_ride_id_fkey FOREIGN KEY (ride_id) REFERENCES public.ride(id);


--
-- TOC entry 5153 (class 2606 OID 986938)
-- Name: ride ride_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride
    ADD CONSTRAINT ride_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 5160 (class 2606 OID 420225)
-- Name: rides_at_trails rides_at_trails_ride_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides_at_trails
    ADD CONSTRAINT rides_at_trails_ride_id_fkey FOREIGN KEY (ride_id) REFERENCES public.ride(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 5161 (class 2606 OID 109072)
-- Name: rides_at_trails rides_at_trails_trail_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides_at_trails
    ADD CONSTRAINT rides_at_trails_trail_id_fkey FOREIGN KEY (trail_id) REFERENCES public.trails(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 5178 (class 2606 OID 986892)
-- Name: trail_images trail_images_trail_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trail_images
    ADD CONSTRAINT trail_images_trail_id_fkey FOREIGN KEY (trail_id) REFERENCES public.trails(id);


--
-- TOC entry 5179 (class 2606 OID 986943)
-- Name: trail_images trail_images_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trail_images
    ADD CONSTRAINT trail_images_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 5176 (class 2606 OID 986920)
-- Name: trail_reviews trail_reviews_trail_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trail_reviews
    ADD CONSTRAINT trail_reviews_trail_id_fkey FOREIGN KEY (trail_id) REFERENCES public.trails(id) ON DELETE SET NULL;


--
-- TOC entry 5177 (class 2606 OID 986948)
-- Name: trail_reviews trail_reviews_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trail_reviews
    ADD CONSTRAINT trail_reviews_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 5159 (class 2606 OID 986933)
-- Name: trails trails_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trails
    ADD CONSTRAINT trails_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 5169 (class 2606 OID 994719)
-- Name: user_push_tokens user_push_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_push_tokens
    ADD CONSTRAINT user_push_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- TOC entry 5149 (class 2606 OID 17573)
-- Name: objects objects_bucketId_fkey; Type: FK CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.objects
    ADD CONSTRAINT "objects_bucketId_fkey" FOREIGN KEY (bucket_id) REFERENCES storage.buckets(id);


--
-- TOC entry 5150 (class 2606 OID 17578)
-- Name: s3_multipart_uploads s3_multipart_uploads_bucket_id_fkey; Type: FK CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.s3_multipart_uploads
    ADD CONSTRAINT s3_multipart_uploads_bucket_id_fkey FOREIGN KEY (bucket_id) REFERENCES storage.buckets(id);


--
-- TOC entry 5151 (class 2606 OID 17583)
-- Name: s3_multipart_uploads_parts s3_multipart_uploads_parts_bucket_id_fkey; Type: FK CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.s3_multipart_uploads_parts
    ADD CONSTRAINT s3_multipart_uploads_parts_bucket_id_fkey FOREIGN KEY (bucket_id) REFERENCES storage.buckets(id);


--
-- TOC entry 5152 (class 2606 OID 17588)
-- Name: s3_multipart_uploads_parts s3_multipart_uploads_parts_upload_id_fkey; Type: FK CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.s3_multipart_uploads_parts
    ADD CONSTRAINT s3_multipart_uploads_parts_upload_id_fkey FOREIGN KEY (upload_id) REFERENCES storage.s3_multipart_uploads(id) ON DELETE CASCADE;


--
-- TOC entry 5168 (class 2606 OID 144699)
-- Name: vector_indexes vector_indexes_bucket_id_fkey; Type: FK CONSTRAINT; Schema: storage; Owner: -
--

ALTER TABLE ONLY storage.vector_indexes
    ADD CONSTRAINT vector_indexes_bucket_id_fkey FOREIGN KEY (bucket_id) REFERENCES storage.buckets_vectors(id);


--
-- TOC entry 5345 (class 0 OID 17242)
-- Dependencies: 359
-- Name: audit_log_entries; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.audit_log_entries ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5346 (class 0 OID 17248)
-- Dependencies: 360
-- Name: flow_state; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.flow_state ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5347 (class 0 OID 17253)
-- Dependencies: 361
-- Name: identities; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.identities ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5348 (class 0 OID 17260)
-- Dependencies: 362
-- Name: instances; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.instances ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5349 (class 0 OID 17265)
-- Dependencies: 363
-- Name: mfa_amr_claims; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.mfa_amr_claims ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5350 (class 0 OID 17270)
-- Dependencies: 364
-- Name: mfa_challenges; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.mfa_challenges ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5351 (class 0 OID 17275)
-- Dependencies: 365
-- Name: mfa_factors; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.mfa_factors ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5352 (class 0 OID 17280)
-- Dependencies: 366
-- Name: one_time_tokens; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.one_time_tokens ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5353 (class 0 OID 17288)
-- Dependencies: 367
-- Name: refresh_tokens; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.refresh_tokens ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5354 (class 0 OID 17294)
-- Dependencies: 369
-- Name: saml_providers; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.saml_providers ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5355 (class 0 OID 17302)
-- Dependencies: 370
-- Name: saml_relay_states; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.saml_relay_states ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5356 (class 0 OID 17308)
-- Dependencies: 371
-- Name: schema_migrations; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.schema_migrations ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5357 (class 0 OID 17311)
-- Dependencies: 372
-- Name: sessions; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.sessions ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5358 (class 0 OID 17316)
-- Dependencies: 373
-- Name: sso_domains; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.sso_domains ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5359 (class 0 OID 17322)
-- Dependencies: 374
-- Name: sso_providers; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.sso_providers ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5360 (class 0 OID 17328)
-- Dependencies: 375
-- Name: users; Type: ROW SECURITY; Schema: auth; Owner: -
--

ALTER TABLE auth.users ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5361 (class 0 OID 17349)
-- Dependencies: 377
-- Name: messages; Type: ROW SECURITY; Schema: realtime; Owner: -
--

ALTER TABLE realtime.messages ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5371 (class 3256 OID 45495)
-- Name: objects allow everything to ride-images u2dcz1_0; Type: POLICY; Schema: storage; Owner: -
--

CREATE POLICY "allow everything to ride-images u2dcz1_0" ON storage.objects FOR INSERT WITH CHECK ((bucket_id = 'ride-images'::text));


--
-- TOC entry 5373 (class 3256 OID 45493)
-- Name: objects allow everything to ride-images u2dcz1_1; Type: POLICY; Schema: storage; Owner: -
--

CREATE POLICY "allow everything to ride-images u2dcz1_1" ON storage.objects FOR SELECT USING ((bucket_id = 'ride-images'::text));


--
-- TOC entry 5370 (class 3256 OID 45496)
-- Name: objects allow everything to ride-images u2dcz1_2; Type: POLICY; Schema: storage; Owner: -
--

CREATE POLICY "allow everything to ride-images u2dcz1_2" ON storage.objects FOR UPDATE USING ((bucket_id = 'ride-images'::text));


--
-- TOC entry 5372 (class 3256 OID 45494)
-- Name: objects allow everything to ride-images u2dcz1_3; Type: POLICY; Schema: storage; Owner: -
--

CREATE POLICY "allow everything to ride-images u2dcz1_3" ON storage.objects FOR DELETE USING ((bucket_id = 'ride-images'::text));


--
-- TOC entry 5362 (class 0 OID 17368)
-- Dependencies: 381
-- Name: buckets; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.buckets ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5367 (class 0 OID 62344)
-- Dependencies: 393
-- Name: buckets_analytics; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.buckets_analytics ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5368 (class 0 OID 144679)
-- Dependencies: 403
-- Name: buckets_vectors; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.buckets_vectors ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5363 (class 0 OID 17377)
-- Dependencies: 382
-- Name: migrations; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.migrations ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5364 (class 0 OID 17381)
-- Dependencies: 383
-- Name: objects; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5365 (class 0 OID 17391)
-- Dependencies: 384
-- Name: s3_multipart_uploads; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.s3_multipart_uploads ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5366 (class 0 OID 17398)
-- Dependencies: 385
-- Name: s3_multipart_uploads_parts; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.s3_multipart_uploads_parts ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5369 (class 0 OID 144689)
-- Dependencies: 404
-- Name: vector_indexes; Type: ROW SECURITY; Schema: storage; Owner: -
--

ALTER TABLE storage.vector_indexes ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5374 (class 6104 OID 17593)
-- Name: supabase_realtime; Type: PUBLICATION; Schema: -; Owner: -
--

CREATE PUBLICATION supabase_realtime WITH (publish = 'insert, update, delete, truncate');


--
-- TOC entry 4697 (class 3466 OID 17635)
-- Name: issue_graphql_placeholder; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER issue_graphql_placeholder ON sql_drop
         WHEN TAG IN ('DROP EXTENSION')
   EXECUTE FUNCTION extensions.set_graphql_placeholder();


--
-- TOC entry 4702 (class 3466 OID 17678)
-- Name: issue_pg_cron_access; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER issue_pg_cron_access ON ddl_command_end
         WHEN TAG IN ('CREATE EXTENSION')
   EXECUTE FUNCTION extensions.grant_pg_cron_access();


--
-- TOC entry 4696 (class 3466 OID 17634)
-- Name: issue_pg_graphql_access; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER issue_pg_graphql_access ON ddl_command_end
         WHEN TAG IN ('CREATE FUNCTION')
   EXECUTE FUNCTION extensions.grant_pg_graphql_access();


--
-- TOC entry 4703 (class 3466 OID 17679)
-- Name: issue_pg_net_access; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER issue_pg_net_access ON ddl_command_end
         WHEN TAG IN ('CREATE EXTENSION')
   EXECUTE FUNCTION extensions.grant_pg_net_access();


--
-- TOC entry 4698 (class 3466 OID 17636)
-- Name: pgrst_ddl_watch; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER pgrst_ddl_watch ON ddl_command_end
   EXECUTE FUNCTION extensions.pgrst_ddl_watch();


--
-- TOC entry 4699 (class 3466 OID 17637)
-- Name: pgrst_drop_watch; Type: EVENT TRIGGER; Schema: -; Owner: -
--

CREATE EVENT TRIGGER pgrst_drop_watch ON sql_drop
   EXECUTE FUNCTION extensions.pgrst_drop_watch();


-- Completed on 2026-04-13 21:57:24 CEST

--
-- PostgreSQL database dump complete
--

\unrestrict c5321SUAA0Eo8cRKmMOb3ZZcnQ2kTeskP5bTB2wLr8beoPa9xd4o1OeCcg8Z5J3

