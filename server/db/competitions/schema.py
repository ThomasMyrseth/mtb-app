import uuid
from datetime import datetime
from typing import Optional
from pydantic import BaseModel, ConfigDict, computed_field


class CompetitionEntrySchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    created_at: datetime
    competition_id: uuid.UUID
    user_id: uuid.UUID
    start_time: datetime
    end_time: datetime
    ride_id: Optional[uuid.UUID] = None
    segment_ride_id: Optional[uuid.UUID] = None

    @computed_field
    @property
    def duration_ms(self) -> int:
        return int((self.end_time - self.start_time).total_seconds() * 1000)


class CompetitionEntryWithUserSchema(BaseModel):
    """Entry enriched with user info, as returned from SQL queries."""
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    competition_id: uuid.UUID
    user_id: uuid.UUID
    start_time: datetime
    end_time: datetime
    duration_ms: int
    global_rank: int
    user_id_val: Optional[uuid.UUID] = None
    firstname: Optional[str] = None
    lastname: Optional[str] = None
    profile_image_url: Optional[str] = None


class CompetitionSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    created_at: datetime
    segment_id: uuid.UUID
    created_by: uuid.UUID
    name: str
    description: Optional[str] = None
    starts_at: datetime
    ends_at: datetime


class CompetitionWithEntriesSchema(CompetitionSchema):
    entries: list[dict] = []
    my_entry: Optional[dict] = None
    my_position: Optional[int] = None
    best_time_ms: Optional[int] = None


class MyCompetitionsSchema(BaseModel):
    created: list[CompetitionSchema] = []
    entered: list[CompetitionSchema] = []
