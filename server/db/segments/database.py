import uuid
from datetime import datetime, timezone
from typing import Any, Optional
from sqlalchemy import Boolean, DateTime, ForeignKey, SmallInteger, String, Text, UniqueConstraint
from sqlalchemy.dialects.postgresql import ARRAY, JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column
from geoalchemy2 import Geography, Geometry
from db.base import Base


class Segment(Base):
    __tablename__ = 'segments'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.now(timezone.utc))
    name: Mapped[Optional[str]] = mapped_column(default='')
    coordinates: Mapped[Optional[Any]] = mapped_column(JSONB)
    created_by: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey('users.id', ondelete='SET NULL'))
    geom: Mapped[Optional[Any]] = mapped_column(Geometry('LINESTRING', srid=4326))
    geom_z10: Mapped[Optional[Any]] = mapped_column(Geometry('LINESTRING', srid=4326))
    geom_z14: Mapped[Optional[Any]] = mapped_column(Geometry('LINESTRING', srid=4326))
    ride_count: Mapped[int] = mapped_column(default=0)
    ridden_by: Mapped[Optional[list[uuid.UUID]]] = mapped_column(ARRAY(UUID(as_uuid=True)), server_default='{}')
    geom_geog: Mapped[Optional[Any]] = mapped_column(Geography)
    trail_id: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey('trails.id', ondelete='SET NULL'), index=True)

class SegmentRide(Base):
    __tablename__ = 'segment_ride'
    __table_args__ = (
        UniqueConstraint('segment_id', 'user_id', 'ride_id', name='uq_segment_ride_segment_user_ride'),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    segment_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey('segments.id', ondelete='CASCADE'), primary_key=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.now(timezone.utc))
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    ride_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey('ride.id', ondelete='CASCADE'), primary_key=True)

    start_time: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    end_time: Mapped[datetime] = mapped_column(DateTime(timezone=True))
