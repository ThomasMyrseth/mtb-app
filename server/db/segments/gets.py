import uuid
from typing import List, Optional
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from .database import Segment, SegmentRide
from .schema import SegmentSchema, SegmentWithRides, SegmentRideSchema


def get_segment(db: Session, segment_id: uuid.UUID) -> Optional[SegmentWithRides]:
    segment = db.execute(select(Segment).where(Segment.id == segment_id)).scalar_one_or_none()
    if not segment:
        return None
    rides = db.execute(
        select(SegmentRide).where(SegmentRide.segment_id == segment_id)
    ).scalars().all()
    schema = SegmentWithRides.model_validate(segment)
    schema.rides = [SegmentRideSchema.model_validate(r) for r in rides]
    return schema

def get_segments_ridden_by(db: Session, user_id: uuid.UUID) -> List[SegmentWithRides]:
    stmt = select(Segment).where(or_(Segment.created_by == user_id, Segment.ridden_by.any(user_id)))
    results = db.execute(stmt).scalars().all()
    return [SegmentWithRides.model_validate(result) for result in results]


def get_segments_by_trail_ids(session: Session, trail_ids: List[uuid.UUID]) -> List[SegmentSchema]:
    if not trail_ids:
        return []
    stmt = select(Segment).where(Segment.trail_id.in_(trail_ids), Segment.coordinates.isnot(None))
    return [SegmentSchema.model_validate(r) for r in session.execute(stmt).scalars().all()]