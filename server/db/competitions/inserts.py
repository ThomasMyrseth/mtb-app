import uuid
from datetime import datetime
from typing import Optional
from sqlalchemy.orm import Session

from .database import Competition, CompetitionEntry
from .schema import CompetitionSchema, CompetitionEntrySchema


def create_competition(
    db: Session,
    segment_id: uuid.UUID,
    created_by: uuid.UUID,
    name: str,
    description: Optional[str],
    starts_at: datetime,
    ends_at: datetime,
) -> CompetitionSchema:
    competition = Competition(
        segment_id=segment_id,
        created_by=created_by,
        name=name,
        description=description,
        starts_at=starts_at,
        ends_at=ends_at,
    )
    db.add(competition)
    db.commit()
    db.refresh(competition)
    return CompetitionSchema.model_validate(competition)


def create_competition_entry(
    db: Session,
    competition_id: uuid.UUID,
    user_id: uuid.UUID,
    start_time: datetime,
    end_time: datetime,
) -> CompetitionEntrySchema:
    entry = CompetitionEntry(
        competition_id=competition_id,
        user_id=user_id,
        start_time=start_time,
        end_time=end_time,
    )
    db.add(entry)
    db.commit()
    db.refresh(entry)
    return CompetitionEntrySchema.model_validate(entry)


def link_ride_to_entry(
    db: Session,
    entry_id: uuid.UUID,
    ride_id: Optional[uuid.UUID],
    segment_ride_id: Optional[uuid.UUID],
) -> Optional[CompetitionEntrySchema]:
    entry = db.get(CompetitionEntry, entry_id)
    if not entry:
        return None
    if ride_id:
        entry.ride_id = ride_id
    if segment_ride_id:
        entry.segment_ride_id = segment_ride_id
    db.commit()
    db.refresh(entry)
    return CompetitionEntrySchema.model_validate(entry)
