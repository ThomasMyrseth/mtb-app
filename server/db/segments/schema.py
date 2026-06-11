import uuid
from datetime import datetime, timezone
from typing import Optional
from typing import Any
from pydantic import BaseModel, ConfigDict, Field, HttpUrl


class SegmentSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = Field(default_factory=uuid.uuid4)
    created_at: Optional[datetime] = Field(default_factory=lambda: datetime.now(timezone.utc))
    name: str = ''
    coordinates: Optional[Any] = None
    created_by: uuid.UUID
    ride_count: int = Field(default=0, ge=0)
    ridden_by: list[uuid.UUID] = []
    trail_id: uuid.UUID


class SegmentRideSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = uuid.uuid4()
    segment_id: uuid.UUID
    created_at: Optional[datetime] = datetime.now(timezone.utc)
    user_id: uuid.UUID
    ride_id: uuid.UUID
    start_time: datetime
    end_time: datetime

class SegmentWithRides(SegmentSchema):
    rides: list[SegmentRideSchema] = []