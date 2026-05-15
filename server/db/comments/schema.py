import uuid
from datetime import datetime
from typing import Optional
from pydantic import BaseModel, ConfigDict
from db.user.schema import UserSchema


class CommentSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    ride_id: Optional[uuid.UUID] = None
    user_id: Optional[uuid.UUID] = None
    comment: Optional[str] = None
    user_name: str = 'unknown'
    user: Optional[UserSchema] = None
