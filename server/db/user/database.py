import uuid
from datetime import datetime
from typing import Optional
from sqlalchemy import Boolean, Computed, DateTime, ForeignKey, Integer, String, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column
from db.base import Base


class User(Base):
    __tablename__ = 'users'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    firstname: Mapped[str] = mapped_column(Text)
    lastname: Mapped[str] = mapped_column(Text)
    email: Mapped[Optional[str]] = mapped_column(index=True)
    nationality: Mapped[Optional[str]]
    profile_image_url: Mapped[Optional[str]]
    bio: Mapped[Optional[str]]
    location: Mapped[Optional[str]]
    apple_sub: Mapped[Optional[str]]
    fullname: Mapped[Optional[str]] = mapped_column(
        Computed("lower(TRIM((firstname || ' ' || lastname)))", persisted=True)
    )
    cover_image_url: Mapped[Optional[str]]
    unit_system: Mapped[Optional[str]] = mapped_column(default='metric')
    total_rides: Mapped[int] = mapped_column(Integer, default=0)
    yearly_rides: Mapped[int] = mapped_column(Integer, default=0)