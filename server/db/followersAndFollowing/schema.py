import uuid
from datetime import datetime
from typing import Optional
from pydantic import BaseModel, ConfigDict


class FollowSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    user_being_followed: uuid.UUID
    follows_user: uuid.UUID
