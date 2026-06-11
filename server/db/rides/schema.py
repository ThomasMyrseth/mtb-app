import uuid
from datetime import datetime
from typing import Optional
from pydantic import BaseModel, ConfigDict, Field

from db.comments.schema import CommentSchema
from db.trails.schema import TrailSchema
from db.user.schema import UserSchema, UserStatsSchema


class RideSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    user_id: Optional[uuid.UUID] = None
    description: Optional[str] = None
    location: Optional[str] = None
    distance: Optional[int] = None
    top_speed: Optional[int] = None
    likes: Optional[int] = Field(default=0, ge=0)
    title: Optional[str] = None
    is_public: bool = False
    started_at: Optional[datetime] = None
    ended_at: Optional[datetime] = None
    imageUrls: Optional[list[str]] = Field(None, alias="images")
    total_airtime: Optional[float] = 0.0
    time_riding_down: Optional[float] = 0.0
    time_riding_up: Optional[float] = 0.0
    moving_time: Optional[float] = 0.0
    still_time: Optional[float] = 0.0
    average_heart_rate: Optional[float] = 0.0
    active_energy_burned: Optional[float] = 0.0
    max_heart_rate: Optional[float] = 0.0
    is_bikepark_mode: bool = False
    laps: Optional[int] = Field(default=0, ge=0)
    simplified_ride_data: Optional[list[dict]] = None
    trail_detection_status: Optional[list[str]] = None
    unmapped_laps: Optional[list[dict]] = None
    bike_id: Optional[uuid.UUID] = None
    bike_name: Optional[str] = None


class RideDataSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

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
    true_heading: Optional[float] = -1.0
    heading_accuracy: Optional[float] = None
    acceleration_x: Optional[float] = -1.0
    acceleration_y: Optional[float] = -1.0
    acceleration_z: Optional[float] = -1.0
    horizontal_accuracy: Optional[float] = -1.0
    vertical_accuracy: Optional[float] = -1.0
    accuracy: Optional[float] = -1.0
    heart_rate: Optional[float] = None


class PostSchema(BaseModel):
    ride: RideSchema
    ride_data: Optional[list[RideDataSchema]] = None
    trails: Optional[list[TrailSchema]] = None
    comments: Optional[list[CommentSchema]] = None
    total_likes: int = 0
    user: Optional[UserSchema] = None
    user_stats: Optional[UserStatsSchema] = None