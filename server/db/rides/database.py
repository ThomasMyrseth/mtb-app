import uuid
from datetime import datetime
from typing import Any, Optional
from sqlalchemy import BigInteger, Boolean, DateTime, ForeignKey, SmallInteger, String
from sqlalchemy.dialects.postgresql import ARRAY, JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column
from geoalchemy2 import Geography, Geometry
from server.db.base import Base


class Ride(Base):
    __tablename__ = 'ride'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    user_id: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey('users.id', ondelete='CASCADE'))
    description: Mapped[Optional[str]]
    location: Mapped[Optional[str]]
    distance: Mapped[Optional[int]] = mapped_column(BigInteger)
    top_speed: Mapped[Optional[int]] = mapped_column(SmallInteger)
    likes: Mapped[Optional[int]] = mapped_column(SmallInteger)
    title: Mapped[Optional[str]]
    is_public: Mapped[bool] = mapped_column(Boolean, default=False)
    started_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    ended_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    images: Mapped[Optional[list[str]]] = mapped_column(ARRAY(String))
    geom: Mapped[Optional[Any]] = mapped_column(Geometry('LINESTRING', srid=4326))
    geom_z10: Mapped[Optional[Any]] = mapped_column(Geometry('LINESTRING', srid=4326))
    geom_z14: Mapped[Optional[Any]] = mapped_column(Geometry('LINESTRING', srid=4326))
    geom_geog: Mapped[Optional[Any]] = mapped_column(Geography)
    total_airtime: Mapped[float] = mapped_column(default=0.0)
    time_riding_down: Mapped[float] = mapped_column(default=0.0)
    time_riding_up: Mapped[float] = mapped_column(default=0.0)
    moving_time: Mapped[float] = mapped_column(default=0.0)
    still_time: Mapped[float] = mapped_column(default=0.0)
    average_heart_rate: Mapped[float] = mapped_column(default=0.0)
    active_energy_burned: Mapped[float] = mapped_column(default=0.0)
    max_heart_rate: Mapped[float] = mapped_column(default=0.0)
    is_bikepark_mode: Mapped[bool] = mapped_column(Boolean, default=False)
    laps: Mapped[int] = mapped_column(SmallInteger, default=0)
    simplified_ride_data: Mapped[Optional[dict]] = mapped_column(JSONB)


class RideData(Base):
    __tablename__ = 'ride_data'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    ride_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey('ride.id', ondelete='CASCADE'))
    timestamp: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    latitude: Mapped[Optional[float]]
    longitude: Mapped[Optional[float]]
    altitude: Mapped[Optional[float]]
    altitude_accuracy: Mapped[Optional[float]]
    heading: Mapped[Optional[float]]
    speed: Mapped[Optional[float]]
    true_heading: Mapped[float] = mapped_column(default=-1.0)
    heading_accuracy: Mapped[Optional[float]]
    acceleration_x: Mapped[float] = mapped_column(default=-1.0)
    acceleration_y: Mapped[float] = mapped_column(default=-1.0)
    acceleration_z: Mapped[float] = mapped_column(default=-1.0)
    horizontal_accuracy: Mapped[float] = mapped_column(default=-1.0)
    vertical_accuracy: Mapped[float] = mapped_column(default=-1.0)
    accuracy: Mapped[float] = mapped_column(default=-1.0)
    heart_rate: Mapped[Optional[float]]
