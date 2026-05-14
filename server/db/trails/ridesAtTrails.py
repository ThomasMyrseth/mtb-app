from typing import List

from sqlalchemy import delete, insert, select, text
from sqlalchemy.orm import Session

from .database import RideAtTrail, Trail
from .schema import TrailSchema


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
    from db.rides.database import Ride
    from db.rides.schema import RideSchema
    rows = session.execute(
        select(Ride)
        .join(RideAtTrail, RideAtTrail.ride_id == Ride.id)
        .where(RideAtTrail.trail_id.in_(trail_ids))
        .distinct()
    ).scalars().all()
    return [RideSchema.model_validate(row).model_dump() for row in rows]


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


def get_trails_ridden_by_user(session: Session, user_id: str, limit: int = 100) -> List[dict]:
    rows = session.execute(
        text("SELECT * FROM get_trails_ridden_by_user(:user_id, :limit)"),
        {"user_id": user_id, "limit": limit}
    ).mappings().all()
    return [dict(row) for row in rows]
