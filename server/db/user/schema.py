import uuid
from datetime import datetime
from typing import Literal, Optional
from pydantic import BaseModel, ConfigDict, EmailStr, Field, HttpUrl


class UserSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    firstname: Optional[str] = None
    lastname: Optional[str] = None
    email: Optional[EmailStr] = None
    nationality: Optional[str] = None
    profile_image_url: Optional[HttpUrl] = None
    bio: Optional[str] = None
    location: Optional[str] = None
    apple_sub: Optional[str] = None
    cover_image_url: Optional[HttpUrl] = None
    unit_system: Literal['metric', 'imperial'] = 'metric'
    total_rides: int = Field(default=0, ge=0)
    yearly_rides: int = Field(default=0, ge=0)
    streak: int = 0

class UserSearchResultSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    firstname: Optional[str] = None
    lastname: Optional[str] = None


class UserPushTokenSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None
    user_id: uuid.UUID
    token: str
    user_email: EmailStr


class WaitlistSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    email: EmailStr
    phone: Optional[str] = None
    has_received_welcome_email: bool = False

class UserStatsSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    user_id: uuid.UUID
    streak: int
    total_rides: int
    yearly_rides: int