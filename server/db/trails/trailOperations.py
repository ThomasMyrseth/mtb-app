import uuid
from typing import Any, Dict, List, Optional

from shapely.geometry import LineString
from sqlalchemy import delete, or_, select, text
from sqlalchemy.orm import Session

from db.downsample import downsample_coords
from .database import Trail
from .schema import TrailSchema, TrailSummarySchema


def get_trail_names_within_distance(session: Session, lng: float, lat: float,
                                     limit: int = 50) -> List[TrailSummarySchema]:
    rows = session.execute(
        text("""
            SELECT
                t.id,
                t.name,
                false AS has_ridden,
                NULL::integer AS my_position,
                (
                    SELECT (EXTRACT(EPOCH FROM MIN(r.ended_at - r.started_at)) * 1000)::integer
                    FROM rides_at_trails rat
                    JOIN ride r ON rat.ride_id = r.id
                    WHERE rat.trail_id = t.id
                      AND r.started_at IS NOT NULL AND r.ended_at IS NOT NULL
                ) AS best_time_ms,
                NULL::integer AS my_time_ms
            FROM trails t
            WHERE t.geom IS NOT NULL
              AND t.name != ''
              AND t.name != ' '
              AND LOWER(t.name) NOT LIKE '%unknown%'
            ORDER BY t.geom_geog <-> ST_SetSRID(ST_MakePoint(:p_lng, :p_lat), 4326)::geography
            LIMIT :p_limit
        """),
        {"p_lng": lng, "p_lat": lat, "p_limit": limit}
    ).mappings().all()
    return [TrailSummarySchema.model_validate(dict(row)) for row in rows]


def insert_trails(session: Session, trails: List[Dict[str, Any]],
                  user_id: Optional[str] = None) -> Dict[str, Any]:
    trail_objs = [
        Trail(
            name=t.get('name', 'unnamed trail'),
            description=t.get('description', ''),
            style=t.get('style', 'unknown'),
            coordinates=t.get('coordinates', []),
            created_by=user_id,
        )
        for t in trails
    ]
    session.add_all(trail_objs)
    session.commit()
    return {
        'success': True,
        'total_processed': len(trails),
        'total_inserted': len(trail_objs),
        'errors': [],
        'trail_ids': [str(t.id) for t in trail_objs],
    }


def get_all_trails(session: Session, limit: int = 100, offset: int = 0) -> List[TrailSchema]:
    rows = session.execute(select(Trail).limit(limit).offset(offset)).scalars().all()
    return [TrailSchema.model_validate(row) for row in rows]


def get_trail_by_id(session: Session, trail_id: str) -> Optional[TrailSchema]:
    row = session.execute(select(Trail).where(Trail.id == trail_id)).scalar_one_or_none()
    print("Queried trail by id, got row: ", row)
    return TrailSchema.model_validate(row) if row else None


def create_trail(session: Session, name: str, description: str, style: str,
                 coordinates: list, created_by: str) -> TrailSchema:
    trail = Trail(name=name, description=description, style=style,
                  coordinates=coordinates, created_by=created_by)
    session.add(trail)
    session.commit()
    session.refresh(trail)
    return TrailSchema.model_validate(trail)


def update_trail(session: Session, trail_id: str, updates: Dict[str, Any]) -> Optional[TrailSchema]:
    row = session.execute(select(Trail).where(Trail.id == trail_id)).scalar_one_or_none()
    if not row:
        return None
    for key, value in updates.items():
        if hasattr(row, key):
            setattr(row, key, value)
    session.commit()
    session.refresh(row)
    return TrailSchema.model_validate(row)


def delete_trail(session: Session, trail_id: str) -> bool:
    result = session.execute(delete(Trail).where(Trail.id == trail_id))
    session.commit()
    return result.rowcount > 0


def search_trails(session: Session, query: str,
                  style: Optional[str] = None) -> List[TrailSchema]:
    stmt = select(Trail)
    if query:
        stmt = stmt.where(or_(Trail.name.ilike(f'%{query}%'), Trail.description.ilike(f'%{query}%')))
    if style:
        stmt = stmt.where(Trail.style == style)
    rows = session.execute(stmt).scalars().all()
    return [TrailSchema.model_validate(row) for row in rows]


def get_trails_within_distance(session: Session, lng: float, lat: float,
                                distance_meters: int = 10000,
                                difficulty: Optional[str] = None,
                                style: Optional[str] = None) -> List[TrailSchema]:
    rows = session.execute(
        text("""
            SELECT
                t.id, t.name, t.description, t.style, t.coordinates,
                t.created_at, t.created_by,
                ST_Distance(
                    ST_SetSRID(ST_MakePoint(:start_lng, :start_lat), 4326)::geography,
                    t.geom::geography
                ) AS distance_from_start
            FROM trails t
            WHERE t.geom IS NOT NULL
              AND ST_DWithin(
                    ST_SetSRID(ST_MakePoint(:start_lng, :start_lat), 4326)::geography,
                    t.geom::geography,
                    :distance_meters
              )
            ORDER BY distance_from_start ASC
        """),
        {"start_lng": lng, "start_lat": lat, "distance_meters": distance_meters}
    ).mappings().all()
    raw = [dict(row) for row in rows]
    if difficulty:
        raw = [r for r in raw if r.get('difficulty') == difficulty]
    if style:
        raw = [r for r in raw if r.get('style') == style]
    return [TrailSchema.model_validate(r) for r in raw]


def get_trails_in_bounds(session: Session, sw_lng: float, sw_lat: float,
                          ne_lng: float, ne_lat: float,
                          difficulty: Optional[str] = None,
                          style: Optional[str] = None) -> List[TrailSchema]:
    rows = session.execute(
        text("""
            SELECT
                t.id, t.name, t.description, t.average_difficulty,
                t.style, t.coordinates, t.created_at, t.created_by::text
            FROM trails t
            WHERE t.geom IS NOT NULL
              AND ST_Intersects(
                    t.geom,
                    ST_MakeEnvelope(:sw_lng, :sw_lat, :ne_lng, :ne_lat, 4326)
              )
        """),
        {"sw_lng": sw_lng, "sw_lat": sw_lat, "ne_lng": ne_lng, "ne_lat": ne_lat}
    ).mappings().all()
    raw = [dict(row) for row in rows]
    if difficulty:
        raw = [r for r in raw if r.get('difficulty') == difficulty]
    if style:
        raw = [r for r in raw if r.get('style') == style]
    return [TrailSchema.model_validate(r) for r in raw]


def get_trails_for_detection(session: Session, lng: float, lat: float,
                              search_radius_meters: int = 15000) -> List[TrailSchema]:
    try:
        return get_trails_within_distance(session, lng, lat, search_radius_meters)
    except Exception:
        return get_all_trails(session, limit=1000)


def get_ridden_trails(session: Session, ride_coordinates: List[List[float]],
                      min_coverage: float = 0.5,
                      match_tolerance_meters: int = 20) -> List[TrailSchema]:
    sampled = downsample_coords(ride_coordinates)
    wkt = LineString(sampled).wkt
    rows = session.execute(
        text("""
            WITH params AS (
                SELECT
                    ST_GeomFromText(:p_ride_geom, 4326) AS ride_geom_4326,
                    ST_Buffer(
                        ST_GeomFromText(:p_ride_geom, 4326)::geography,
                        :p_match_tolerance_meters
                    )::geometry AS ride_buffer_geom
            ),
            candidates AS (
                SELECT
                    t.id, t.name, t.description, t.style, t.coordinates,
                    t.created_at, t.created_by, t.geom, t.geom_geog,
                    ST_Length(t.geom_geog) AS total_length_m
                FROM trails t
                CROSS JOIN params p
                WHERE p.ride_geom_4326 IS NOT NULL
                  AND t.geom IS NOT NULL AND t.geom_geog IS NOT NULL
                  AND ST_DWithin(t.geom_geog, p.ride_geom_4326::geography, :p_match_tolerance_meters)
            ),
            measured AS (
                SELECT
                    c.id, c.name, c.description, c.style, c.coordinates,
                    c.created_at, c.created_by, c.total_length_m,
                    COALESCE(ST_Length(ST_Intersection(c.geom, p.ride_buffer_geom)::geography), 0) AS matched_length_m
                FROM candidates c CROSS JOIN params p
            )
            SELECT
                m.id, m.name, m.description, m.style, m.coordinates,
                m.created_at, m.created_by, m.matched_length_m, m.total_length_m,
                CASE WHEN m.total_length_m > 0 THEN m.matched_length_m / m.total_length_m ELSE 0 END AS coverage_ratio
            FROM measured m
            WHERE CASE WHEN m.total_length_m > 0 THEN m.matched_length_m / m.total_length_m ELSE 0 END >= :p_min_coverage
            ORDER BY coverage_ratio DESC, m.name
        """),
        {"p_ride_geom": wkt, "p_min_coverage": min_coverage,
         "p_match_tolerance_meters": match_tolerance_meters}
    ).mappings().all()
    return [TrailSchema.model_validate(dict(row)) for row in rows]


def get_all_trail_names_with_best_times(session: Session, lon: float,
                                         lat: float) -> List[TrailSummarySchema]:
    rows = session.execute(
        text("""
            SELECT
                t.id,
                t.name,
                false AS has_ridden,
                NULL::integer AS my_position,
                (EXTRACT(EPOCH FROM MIN(r.ended_at - r.started_at)) * 1000)::bigint AS best_time_ms,
                NULL::integer AS my_time_ms
            FROM trails t
            LEFT JOIN rides_at_trails rat ON rat.trail_id = t.id
            LEFT JOIN ride r ON rat.ride_id = r.id
              AND r.started_at IS NOT NULL AND r.ended_at IS NOT NULL
            WHERE t.geom IS NOT NULL
              AND ST_DWithin(
                    t.geom::geography,
                    ST_SetSRID(ST_MakePoint(:lon, :lat), 4326)::geography,
                    50000
              )
            GROUP BY t.id, t.name
            ORDER BY t.name
        """),
        {"lon": lon, "lat": lat}
    ).mappings().all()
    return [TrailSummarySchema.model_validate(dict(row)) for row in rows]


def get_trail_at_point(session: Session, lat: float, lng: float,
                        tolerance_meters: float = 50.0) -> Optional[TrailSchema]:
    rows = session.execute(
        text("""
            SELECT
                t.*,
                ST_Distance(t.geom_geog, ST_SetSRID(ST_MakePoint(:p_lng, :p_lat), 4326)::geography) AS distance_meters
            FROM trails t
            WHERE t.geom_geog IS NOT NULL
              AND ST_DWithin(t.geom_geog, ST_SetSRID(ST_MakePoint(:p_lng, :p_lat), 4326)::geography, :p_tolerance_meters)
            ORDER BY distance_meters ASC
            LIMIT 1
        """),
        {"p_lat": lat, "p_lng": lng, "p_tolerance_meters": tolerance_meters}
    ).mappings().all()
    return TrailSchema.model_validate(dict(rows[0])) if rows else None
