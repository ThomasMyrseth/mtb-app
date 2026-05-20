import uuid
from datetime import datetime
from typing import Optional
from pydantic import BaseModel


class LikeSchema(BaseModel):
    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    liked_by: uuid.UUID
    ride_id: uuid.UUID
