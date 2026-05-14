import uuid
from datetime import datetime
from typing import Any, Optional
from sqlalchemy import Boolean, DateTime, ForeignKey, SmallInteger, String, Text
from sqlalchemy.dialects.postgresql import ARRAY, JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column
from geoalchemy2 import Geography, Geometry
from server.db.base import Base


class Trail(Base):
    __tablename__ = 'trails'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    name: Mapped[str] = mapped_column(default='')
    description: Mapped[str] = mapped_column(default='')
    style: Mapped[Optional[str]]
    coordinates: Mapped[Optional[dict]] = mapped_column(JSONB)
    created_by: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey('users.id', ondelete='SET NULL'))
    geom: Mapped[Optional[Any]] = mapped_column(Geometry('LINESTRING', srid=4326))
    geom_z10: Mapped[Optional[Any]] = mapped_column(Geometry('LINESTRING', srid=4326))
    geom_z14: Mapped[Optional[Any]] = mapped_column(Geometry('LINESTRING', srid=4326))
    ride_count: Mapped[int] = mapped_column(default=0)
    ridden_by: Mapped[Optional[list[uuid.UUID]]] = mapped_column(ARRAY(UUID(as_uuid=True)), server_default='{}')
    geom_geog: Mapped[Optional[Any]] = mapped_column(Geography)
    image_urls: Mapped[list[str]] = mapped_column(ARRAY(String), server_default='{}')
    average_rating: Mapped[Optional[float]]
    average_difficulty: Mapped[Optional[float]]
    average_flowiness: Mapped[Optional[float]]
    average_roughness: Mapped[Optional[float]]
    average_speedyness: Mapped[Optional[float]]
    average_crowdiness: Mapped[Optional[float]]
    has_jumps: Mapped[Optional[bool]]


class TrailImage(Base):
    __tablename__ = 'trail_images'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    trail_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey('trails.id', ondelete='CASCADE'))
    user_id: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey('users.id', ondelete='SET NULL'))
    image_url: Mapped[str]
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))


class TrailReview(Base):
    __tablename__ = 'trail_reviews'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    trail_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey('trails.id', ondelete='CASCADE'))
    user_id: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey('users.id', ondelete='SET NULL'))
    rating: Mapped[Optional[int]] = mapped_column(SmallInteger)
    difficulty: Mapped[Optional[str]]
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    flowiness: Mapped[Optional[int]] = mapped_column(SmallInteger)
    roughness: Mapped[Optional[int]] = mapped_column(SmallInteger)
    speedyness: Mapped[Optional[int]] = mapped_column(SmallInteger)
    has_jumps: Mapped[Optional[bool]]
    crowdiness: Mapped[Optional[int]] = mapped_column(SmallInteger)
    review: Mapped[Optional[str]]


class RideAtTrail(Base):
    __tablename__ = 'rides_at_trails'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    ride_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey('ride.id', ondelete='CASCADE'))
    trail_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey('trails.id', ondelete='CASCADE'))
