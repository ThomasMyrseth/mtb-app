"""Reel ORM model and status enum.

Uses SQLAlchemy 2.0 Mapped/mapped_column — no legacy Column() calls.
Schema is created via Base.metadata.create_all() — no Alembic in this project.
"""
from __future__ import annotations

from datetime import datetime
from enum import StrEnum
from typing import Optional

from sqlalchemy import String, Integer, DateTime, Text, UniqueConstraint
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class Base(DeclarativeBase):
    """Declarative base for the instagramscraper project only."""
    pass


class ReelStatus(StrEnum):
    """Lifecycle statuses for a scraped reel."""

    SCRAPED = "scraped"
    DOWNLOADED = "downloaded"
    CAPTIONED = "captioned"
    SCHEDULED = "scheduled"
    PUBLISHED = "published"
    FAILED = "failed"


class Reel(Base):
    """
    Represents one Instagram reel moving through the pipeline.

    video_url         — original URL from Apify (may expire)
    video_public_url  — Supabase Storage CDN URL (stable, used for Instagram publishing)
    local_video_path  — local MP4 archive path
    """

    __tablename__ = "reels"
    __table_args__ = (UniqueConstraint("shortcode", name="uq_reels_shortcode"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    shortcode: Mapped[str] = mapped_column(String(64), nullable=False, unique=True, index=True)
    original_post_url: Mapped[str] = mapped_column(Text, nullable=False)
    creator_username: Mapped[str] = mapped_column(String(128), nullable=False)
    caption_original: Mapped[str] = mapped_column(Text, nullable=False, default="")
    caption_generated: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    video_url: Mapped[str] = mapped_column(Text, nullable=False)
    video_public_url: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    local_video_path: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    status: Mapped[str] = mapped_column(
        String(32), nullable=False, default=ReelStatus.SCRAPED
    )
    scheduled_for: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    published_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False
    )
    likes: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    def __repr__(self) -> str:
        return f"<Reel shortcode={self.shortcode!r} status={self.status!r}>"
