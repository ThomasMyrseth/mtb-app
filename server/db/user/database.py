import uuid
from datetime import datetime
from typing import Optional
from sqlalchemy import Boolean, Computed, DateTime, ForeignKey, Integer, String, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column
from server.db.base import Base


class User(Base):
    __tablename__ = 'users'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    firstname: Mapped[Optional[str]]
    lastname: Mapped[Optional[str]]
    email: Mapped[Optional[str]]
    nationality: Mapped[Optional[str]]
    profile_image_url: Mapped[Optional[str]]
    bio: Mapped[Optional[str]]
    location: Mapped[Optional[str]]
    apple_sub: Mapped[Optional[str]]
    fullname: Mapped[Optional[str]] = mapped_column(
        Computed("lower(TRIM((firstname || ' ' || lastname)))", persisted=True)
    )
    cover_image_url: Mapped[Optional[str]]
    unit_system: Mapped[str] = mapped_column(default='metric')
    total_rides: Mapped[int] = mapped_column(Integer, default=0)
    yearly_rides: Mapped[int] = mapped_column(Integer, default=0)


class UserPushToken(Base):
    __tablename__ = 'user_push_tokens'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey('auth.users.id', ondelete='CASCADE'))
    token: Mapped[str] = mapped_column(String, unique=True)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    user_email: Mapped[str]


class Waitlist(Base):
    __tablename__ = 'waitlist'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    email: Mapped[str] = mapped_column(String, unique=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    phone: Mapped[Optional[str]]
    has_received_welcome_email: Mapped[bool] = mapped_column(Boolean, default=False)
