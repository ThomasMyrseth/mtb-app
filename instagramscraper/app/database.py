# instagramscraper/app/database.py
"""SQLAlchemy 2.0 database layer for the Singletrack MTB bot.

Uses SQLite as the backing engine (separate from the server's Supabase PostgreSQL).
Schema is created via Base.metadata.create_all() — no Alembic in this project.
"""
from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

from loguru import logger
from sqlalchemy import create_engine, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, sessionmaker

from app.models.reel import Base, Reel, ReelStatus

# Statuses that count as "in the queue" (not yet done or failed)
_UNPUBLISHED_STATUSES = (
    ReelStatus.SCRAPED,
    ReelStatus.DOWNLOADED,
    ReelStatus.CAPTIONED,
    ReelStatus.SCHEDULED,
)


def create_session_factory(db_path: str) -> sessionmaker[Session]:
    """Create a SQLAlchemy session factory for a SQLite database at db_path."""
    engine = create_engine(
        f"sqlite:///{db_path}",
        connect_args={"check_same_thread": False},
    )
    Base.metadata.create_all(engine)
    logger.info("Database schema ready at {}", db_path)
    return sessionmaker(bind=engine, expire_on_commit=False)


class Database:
    """Thin CRUD wrapper around a SQLAlchemy session factory."""

    def __init__(self, session_factory: sessionmaker[Session]) -> None:
        self._Session = session_factory

    def shortcode_exists(self, shortcode: str) -> bool:
        """Return True if a reel with this shortcode is already stored."""
        with self._Session() as session:
            result = session.execute(
                select(Reel.id).where(Reel.shortcode == shortcode)
            ).first()
        return result is not None

    def insert_reel(self, reel: Reel) -> int | None:
        """
        Persist a new reel. Returns the new row ID, or None if the
        shortcode already exists (INSERT OR IGNORE semantics).
        """
        if not reel.created_at:
            reel.created_at = datetime.now(timezone.utc)
        try:
            with self._Session() as session:
                session.add(reel)
                session.commit()
                logger.debug("Inserted reel shortcode={}", reel.shortcode)
                return reel.id
        except IntegrityError:
            logger.debug("Skipped duplicate shortcode: {}", reel.shortcode)
            return None

    def get_reel_by_id(self, reel_id: int) -> Reel | None:
        """Fetch a reel by primary key."""
        with self._Session() as session:
            return session.get(Reel, reel_id)

    def update_reel(self, reel_id: int, **fields: Any) -> None:
        """
        Update one or more fields on a reel by ID.

        Usage:
            db.update_reel(1, status=ReelStatus.DOWNLOADED, local_video_path="/dl/v.mp4")
            db.update_reel(2, status=ReelStatus.CAPTIONED, caption_generated="...")
            db.update_reel(3, status=ReelStatus.PUBLISHED, published_at=datetime.now(utc))
        """
        with self._Session() as session:
            reel = session.get(Reel, reel_id)
            if reel is None:
                logger.warning("update_reel: reel id={} not found", reel_id)
                return
            for key, value in fields.items():
                setattr(reel, key, value)
            session.commit()

    def count_unpublished(self) -> int:
        """Return count of reels in the queue (not yet published or failed)."""
        with self._Session() as session:
            result = session.execute(
                select(Reel).where(Reel.status.in_(_UNPUBLISHED_STATUSES))
            ).scalars().all()
        return len(result)

    def get_next_queued_reel(self) -> Reel | None:
        """Return the oldest captioned reel ready to publish."""
        with self._Session() as session:
            return session.execute(
                select(Reel)
                .where(Reel.status == ReelStatus.CAPTIONED)
                .order_by(Reel.created_at.asc())
                .limit(1)
            ).scalars().first()

    def mark_failed(self, reel_id: int) -> None:
        """Mark a reel as failed."""
        self.update_reel(reel_id, status=ReelStatus.FAILED)
