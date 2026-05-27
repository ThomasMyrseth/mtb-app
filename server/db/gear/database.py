import uuid
from datetime import datetime
from sqlalchemy import DateTime, ForeignKey
from sqlalchemy.orm import Mapped, mapped_column
from sqlalchemy.dialects.postgresql import UUID
from db.base import Base


class Gear(Base):
    __tablename__ = 'Gear'

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    owned_by: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey('users.id', ondelete='CASCADE'))
    name: Mapped[str] = mapped_column()
    description: Mapped[str] = mapped_column()
    type: Mapped[str] = mapped_column()
    brand: Mapped[str] = mapped_column()
    url: Mapped[str] = mapped_column()
