# instagramscraper/app/tasks/publish_task.py
"""
publish_post task.

Picks the oldest CAPTIONED reel from the queue and publishes it to Instagram
using the video_public_url (Supabase Storage CDN URL). Updates status to
PUBLISHED on success, FAILED on failure.

Called by the scheduler at 10:00 and 18:00 UTC daily.
"""
from __future__ import annotations

from datetime import datetime, timezone

from loguru import logger

from app.database import Database
from app.models.reel import ReelStatus
from app.services.instagram_service import InstagramService


def publish_post(db: Database, instagram_service: InstagramService) -> None:
    """
    Publish the next queued reel to Instagram.

    Safe to call when queue is empty (no-op with a warning log).
    """
    reel = db.get_next_queued_reel()
    if reel is None:
        logger.warning("No captioned reels in queue — skipping publish.")
        return

    if not reel.video_public_url:
        logger.error(
            "Reel {} has no video_public_url — marking failed", reel.shortcode
        )
        db.mark_failed(reel.id)
        return

    logger.info(
        "Publishing reel {} from @{}", reel.shortcode, reel.creator_username
    )

    caption = reel.caption_generated or reel.caption_original
    post_id = instagram_service.publish_reel(
        video_url=reel.video_public_url,
        caption=caption,
    )

    if post_id:
        db.update_reel(
            reel.id,
            status=ReelStatus.PUBLISHED,
            published_at=datetime.now(timezone.utc),
        )
        logger.info(
            "✅ Published reel {} → Instagram post {}", reel.shortcode, post_id
        )
    else:
        db.mark_failed(reel.id)
        logger.error("❌ Failed to publish reel {}", reel.shortcode)
