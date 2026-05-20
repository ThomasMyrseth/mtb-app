import uuid
from datetime import datetime
from typing import Optional
from pydantic import BaseModel


class UserPushTokenSchema(BaseModel):
    id: Optional[uuid.UUID] = None
    user_id: Optional[uuid.UUID] = None
    user_email: str = ''
    token: str
    created_at: Optional[datetime] = None

    model_config = {"from_attributes": True}


class NotificationSchema(BaseModel):
    id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None
    user_id: Optional[uuid.UUID] = None
    type: str = 'general'
    title: str
    body: str
    data_json: Optional[dict] = None
    read_status: bool = False

    model_config = {"from_attributes": True}
