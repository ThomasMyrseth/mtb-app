-- WARNING: This schema is for context only and is not meant to be run.
-- Table order and constraints may not be valid for execution.

CREATE TABLE public.comments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  ride_id text,
  user_id text,
  comment text,
  user_name text DEFAULT 'unknown'::text,
  CONSTRAINT comments_pkey PRIMARY KEY (id),
  CONSTRAINT comments_ride_id_fkey FOREIGN KEY (ride_id) REFERENCES public.ride(id),
  CONSTRAINT comments_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id)
);
CREATE TABLE public.follows (
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  user_being_followed text DEFAULT gen_random_uuid(),
  follows_user text DEFAULT gen_random_uuid(),
  id uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
  CONSTRAINT follows_pkey PRIMARY KEY (id),
  CONSTRAINT follows_follows_user_fkey FOREIGN KEY (follows_user) REFERENCES public.users(id),
  CONSTRAINT follows_user_being_followed_fkey FOREIGN KEY (user_being_followed) REFERENCES public.users(id)
);
CREATE TABLE public.likes (
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  liked_by text,
  ride_id text,
  id text NOT NULL UNIQUE,
  CONSTRAINT likes_pkey PRIMARY KEY (id),
  CONSTRAINT likes_ride_id_fkey FOREIGN KEY (ride_id) REFERENCES public.ride(id),
  CONSTRAINT likes_liked_by_fkey FOREIGN KEY (liked_by) REFERENCES public.users(id)
);
CREATE TABLE public.ride (
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  user_id text,
  description text,
  location text,
  distance smallint,
  top_speed smallint,
  likes smallint,
  title text,
  is_public boolean DEFAULT false,
  started_at timestamp with time zone,
  ended_at timestamp with time zone,
  id text NOT NULL DEFAULT ''::text UNIQUE,
  images ARRAY,
  CONSTRAINT ride_pkey PRIMARY KEY (id),
  CONSTRAINT ride_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id)
);
CREATE TABLE public.ride_data (
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  timestamp timestamp with time zone,
  latitude double precision,
  longitude double precision,
  altitude double precision,
  altitude_accuracy double precision,
  heading real,
  speed real,
  id text NOT NULL DEFAULT ''::text,
  ride_id text,
  true_heading double precision DEFAULT '-1'::double precision,
  heading_accuracy double precision,
  acceleration_x double precision DEFAULT '-1'::double precision,
  acceleration_y double precision DEFAULT '-1'::double precision,
  acceleration_z double precision DEFAULT '-1'::double precision,
  horizontal_accuracy double precision DEFAULT '-1'::double precision,
  vertical_accuracy double precision DEFAULT '-1'::double precision,
  accuracy double precision DEFAULT '-1'::double precision,
  CONSTRAINT ride_data_pkey PRIMARY KEY (id),
  CONSTRAINT ride_data_ride_id_fkey FOREIGN KEY (ride_id) REFERENCES public.ride(id)
);
CREATE TABLE public.rides_at_trails (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  ride_id text DEFAULT gen_random_uuid(),
  trail_id uuid DEFAULT gen_random_uuid(),
  CONSTRAINT rides_at_trails_pkey PRIMARY KEY (id),
  CONSTRAINT rides_at_trails_ride_id_fkey FOREIGN KEY (ride_id) REFERENCES public.ride(id),
  CONSTRAINT rides_at_trails_trail_id_fkey FOREIGN KEY (trail_id) REFERENCES public.trails(id)
);
CREATE TABLE public.spatial_ref_sys (
  srid integer NOT NULL CHECK (srid > 0 AND srid <= 998999),
  auth_name character varying,
  auth_srid integer,
  srtext character varying,
  proj4text character varying,
  CONSTRAINT spatial_ref_sys_pkey PRIMARY KEY (srid)
);
CREATE TABLE public.trails (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  name text DEFAULT ''::text,
  description text DEFAULT ''::text,
  difficulty text,
  style text,
  coordinates jsonb,
  created_by text DEFAULT ''::text,
  geom USER-DEFINED,
  geom_z10 geometry(LineString, 4326),  -- Simplified for zoom 8-11 (~50m tolerance)
  geom_z14 geometry(LineString, 4326),  -- Simplified for zoom 12-18 (~10m tolerance)
  CONSTRAINT trails_pkey PRIMARY KEY (id),
  CONSTRAINT trails_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id)
);
-- Indexes for tile queries
-- CREATE INDEX IF NOT EXISTS idx_trails_geom_z10 ON trails USING GIST(geom_z10);
-- CREATE INDEX IF NOT EXISTS idx_trails_geom_z14 ON trails USING GIST(geom_z14);
CREATE TABLE public.users (
  id text NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  firstname text,
  lastname text,
  email text,
  nationality text,
  profile_image_url text,
  bio text,
  location text,
  apple_sub text,
  fullname text DEFAULT lower(TRIM(BOTH FROM ((firstname || ' '::text) || lastname))),
  CONSTRAINT users_pkey PRIMARY KEY (id)
);