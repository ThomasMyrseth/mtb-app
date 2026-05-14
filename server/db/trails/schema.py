import uuid
from datetime import datetime
from typing import Optional
from pydantic import BaseModel, ConfigDict, Field, HttpUrl


class TrailSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    name: str = ''
    description: str = ''
    style: Optional[str] = None
    coordinates: Optional[dict] = None
    created_by: Optional[uuid.UUID] = None
    ride_count: int = Field(default=0, ge=0)
    ridden_by: list[uuid.UUID] = []
    image_urls: list[str] = []
    average_rating: Optional[float] = None
    average_difficulty: Optional[float] = None
    average_flowiness: Optional[float] = None
    average_roughness: Optional[float] = None
    average_speedyness: Optional[float] = None
    average_crowdiness: Optional[float] = None
    has_jumps: Optional[bool] = None


class TrailSummarySchema(BaseModel):
    """Result schema for trail RPC functions that return name/leaderboard data."""
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str
    has_ridden: Optional[bool] = None
    my_position: Optional[int] = None
    best_time_ms: Optional[int] = None
    my_time_ms: Optional[int] = None


class TrailImageSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    trail_id: uuid.UUID
    user_id: Optional[uuid.UUID] = None
    image_url: HttpUrl


class TrailReviewSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    trail_id: uuid.UUID
    user_id: Optional[uuid.UUID] = None
    rating: Optional[int] = Field(default=None, ge=0, le=10)
    difficulty: Optional[str] = None
    flowiness: Optional[int] = Field(default=None, ge=0, le=10)
    roughness: Optional[int] = Field(default=None, ge=0, le=10)
    speedyness: Optional[int] = Field(default=None, ge=0, le=10)
    has_jumps: Optional[bool] = None
    crowdiness: Optional[int] = Field(default=None, ge=0, le=10)
    review: Optional[str] = None


class RideAtTrailSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    ride_id: uuid.UUID
    trail_id: uuid.UUID
