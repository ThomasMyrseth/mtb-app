import uuid
from datetime import datetime
from typing import Optional
from pydantic import BaseModel
from server.db.user.database import User


class CommentSchema(BaseModel):
    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    ride_id: Optional[uuid.UUID] = None
    user_id: Optional[uuid.UUID] = None
    comment: Optional[str] = None
    user_name: str = 'unknown'
    user: Optional[User] = None
