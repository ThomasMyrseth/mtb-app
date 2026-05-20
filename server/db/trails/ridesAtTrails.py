from typing import List

from sqlalchemy import delete, insert, select, text
from sqlalchemy.orm import Session

from .database import RideAtTrail, Trail
from .schema import TrailSchema, TrailSummarySchema
from db.rides.database import Ride
from db.rides.schema import RideSchema

def add_ride_to_trail(session: Session, ride_id: str, trail_id: str) -> None:
    session.execute(insert(RideAtTrail).values(ride_id=ride_id, trail_id=trail_id))
    session.commit()


def add_ride_to_multiple_trails(session: Session, ride_id: str, trail_ids: List[str]) -> None:
    session.execute(
        insert(RideAtTrail),
        [{'ride_id': ride_id, 'trail_id': trail_id} for trail_id in trail_ids]
    )
    session.commit()


def get_trails_for_ride(session: Session, ride_id: str) -> List[TrailSchema]:
    rows = session.execute(
        select(Trail)
        .join(RideAtTrail, RideAtTrail.trail_id == Trail.id)
        .where(RideAtTrail.ride_id == ride_id)
    ).scalars().all()
    return [TrailSchema.model_validate(row) for row in rows]


def get_rides_for_trails(session: Session, trail_ids: List[str]) -> List[dict]:
    rows = session.execute(
        select(Ride)
        .join(RideAtTrail, RideAtTrail.ride_id == Ride.id)
        .where(RideAtTrail.trail_id.in_(trail_ids))
        .distinct()
    ).scalars().all()
    return [RideSchema.model_validate(row).model_dump(mode="json") for row in rows]


def remove_ride_from_trail(session: Session, ride_id: str, trail_id: str) -> bool:
    result = session.execute(
        delete(RideAtTrail)
        .where(RideAtTrail.ride_id == ride_id)
        .where(RideAtTrail.trail_id == trail_id)
    )
    session.commit()
    return result.rowcount > 0


def remove_all_trails_for_ride(session: Session, ride_id: str) -> None:
    session.execute(delete(RideAtTrail).where(RideAtTrail.ride_id == ride_id))
    session.commit()


def update_ride_trail_associations(session: Session, ride_id: str, trail_ids: List[str]) -> None:
    session.execute(delete(RideAtTrail).where(RideAtTrail.ride_id == ride_id))
    if trail_ids:
        session.execute(
            insert(RideAtTrail),
            [{'ride_id': ride_id, 'trail_id': trail_id} for trail_id in trail_ids]
        )
    session.commit()


def get_trails_ridden_by_user(session: Session, user_id: str, limit: int = 100) -> List[TrailSummarySchema]:
    rows = session.execute(
        text("""
            SELECT
                t.id,
                t.name,
                true AS has_ridden,
                (
                    SELECT (EXTRACT(EPOCH FROM (r2.ended_at - r2.started_at)) * 1000)::integer
                    FROM rides_at_trails rat2
                    JOIN ride r2 ON rat2.ride_id = r2.id
                    WHERE rat2.trail_id = t.id
                      AND r2.user_id = CAST(:user_id AS uuid)
                      AND r2.started_at IS NOT NULL AND r2.ended_at IS NOT NULL
                    ORDER BY (r2.ended_at - r2.started_at) ASC
                    LIMIT 1
                ) AS my_time_ms,
                (
                    SELECT (EXTRACT(EPOCH FROM (r2.ended_at - r2.started_at)) * 1000)::integer
                    FROM rides_at_trails rat2
                    JOIN ride r2 ON rat2.ride_id = r2.id
                    WHERE rat2.trail_id = t.id
                      AND r2.started_at IS NOT NULL AND r2.ended_at IS NOT NULL
                    ORDER BY (r2.ended_at - r2.started_at) ASC
                    LIMIT 1
                ) AS best_time_ms,
                (
                    SELECT COUNT(*)::integer + 1
                    FROM (
                        SELECT r2.user_id, MIN(r2.ended_at - r2.started_at) AS best_time
                        FROM rides_at_trails rat2
                        JOIN ride r2 ON rat2.ride_id = r2.id
                        WHERE rat2.trail_id = t.id
                          AND r2.started_at IS NOT NULL AND r2.ended_at IS NOT NULL
                        GROUP BY r2.user_id
                    ) lb
                    WHERE lb.best_time < (
                        SELECT MIN(r2.ended_at - r2.started_at)
                        FROM rides_at_trails rat2
                        JOIN ride r2 ON rat2.ride_id = r2.id
                        WHERE rat2.trail_id = t.id
                          AND r2.user_id = CAST(:user_id AS uuid)
                          AND r2.started_at IS NOT NULL AND r2.ended_at IS NOT NULL
                    )
                ) AS my_position
            FROM rides_at_trails rat
            JOIN ride r ON rat.ride_id = r.id
            JOIN trails t ON rat.trail_id = t.id
            WHERE r.user_id = CAST(:user_id AS uuid)
            GROUP BY t.id, t.name
            ORDER BY t.name
            LIMIT :limit
        """),
        {"user_id": user_id, "limit": limit}
    ).mappings().all()
    return [TrailSummarySchema.model_validate(dict(row)) for row in rows]
