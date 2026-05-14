import uuid
from datetime import datetime
from typing import Optional
from pydantic import BaseModel, Field

from db.comments.schema import CommentSchema
from db.trails.schema import TrailSchema
from db.user.schema import UserSchema, UserStatsSchema


class RideSchema(BaseModel):
    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    user_id: Optional[uuid.UUID] = None
    description: Optional[str] = None
    location: Optional[str] = None
    distance: Optional[int] = None
    top_speed: Optional[int] = None
    likes: int = Field(default=0, ge=0)
    title: Optional[str] = None
    is_public: bool = False
    started_at: Optional[datetime] = None
    ended_at: Optional[datetime] = None
    images: Optional[list[str]] = None
    total_airtime: float = 0.0
    time_riding_down: float = 0.0
    time_riding_up: float = 0.0
    moving_time: float = 0.0
    still_time: float = 0.0
    average_heart_rate: float = 0.0
    active_energy_burned: float = 0.0
    max_heart_rate: float = 0.0
    is_bikepark_mode: bool = False
    laps: int = Field(default=0, ge=0)
    simplified_ride_data: Optional[dict] = None


class RideDataSchema(BaseModel):
    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    ride_id: uuid.UUID
    timestamp: Optional[datetime] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    altitude: Optional[float] = None
    altitude_accuracy: Optional[float] = None
    heading: Optional[float] = None
    speed: Optional[float] = None
    true_heading: float = -1.0
    heading_accuracy: Optional[float] = None
    acceleration_x: float = -1.0
    acceleration_y: float = -1.0
    acceleration_z: float = -1.0
    horizontal_accuracy: float = -1.0
    vertical_accuracy: float = -1.0
    accuracy: float = -1.0
    heart_rate: Optional[float] = None


class PostSchema(BaseModel):
    ride: RideSchema
    ride_data: Optional[list[RideDataSchema]] = None
    trails: Optional[list[TrailSchema]] = None
    comments: Optional[list[CommentSchema]] = None
    total_likes: int = 0
    user: Optional[UserSchema] = None
    user_stats: Optional[UserStatsSchema] = None