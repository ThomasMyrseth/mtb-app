# instagramscraper/app/tasks/scrape_task.py
"""
check_and_refill_queue task.

Pipeline for each new reel:
  1. Apify scrape → get ApifyReel (shortcode, video_url, etc.)
  2. Save to DB as SCRAPED
  3. Download MP4 locally (archive copy)
  4. Upload to Supabase Storage → get stable public URL (video_public_url)
  5. Generate OpenAI caption
  6. Update DB to CAPTIONED with caption + video_public_url

If queue >= threshold → skip entirely (no-op).
"""
from __future__ import annotations

import random
from datetime import datetime, timezone

from loguru import logger

from app.database import Database
from app.models.reel import Reel, ReelStatus
from app.services.apify_service import ApifyService
from app.services.caption_service import CaptionService
from app.services.downloader import Downloader
from app.services.supabase_storage import SupabaseStorageService
from app.utils.creators import load_creators


def check_and_refill_queue(
    db: Database,
    creators_csv: str,
    threshold: int,
    max_reels_per_creator: int,
    apify_service: ApifyService,
    downloader: Downloader,
    storage_service: SupabaseStorageService,
    caption_service: CaptionService,
    sample_size: int = 3,
) -> None:
    """
    Check the unpublished queue. If below threshold, scrape and process new reels.

    Safe to call on any schedule — no-op when queue is healthy.
    """
    count = db.count_unpublished()
    logger.info("Unpublished queue: {} (threshold: {})", count, threshold)

    if count >= threshold:
        logger.info("Queue is full — skipping scrape.")
        return

    all_creators = load_creators(creators_csv)
    creators = random.sample(all_creators, min(sample_size, len(all_creators)))
    logger.info(
        "Queue is low — sampling {}/{} creators: {}",
        len(creators),
        len(all_creators),
        ", ".join(f"@{c}" for c in creators),
    )

    for creator in creators:
        _process_creator(
            creator=creator,
            db=db,
            max_reels=max_reels_per_creator,
            apify_service=apify_service,
            downloader=downloader,
            storage_service=storage_service,
            caption_service=caption_service,
        )


def _process_creator(
    creator: str,
    db: Database,
    max_reels: int,
    apify_service: ApifyService,
    downloader: Downloader,
    storage_service: SupabaseStorageService,
    caption_service: CaptionService,
) -> None:
    reels = apify_service.scrape_reels(creator, max_reels=max_reels)

    for apify_reel in reels:
        if db.shortcode_exists(apify_reel.shortcode):
            logger.debug("Skipping duplicate: {}", apify_reel.shortcode)
            continue

        # Step 1: Insert as SCRAPED
        reel = Reel(
            shortcode=apify_reel.shortcode,
            original_post_url=apify_reel.original_post_url,
            creator_username=apify_reel.creator_username,
            caption_original=apify_reel.caption_original,
            video_url=apify_reel.video_url,
            likes=apify_reel.likes,
            status=ReelStatus.SCRAPED,
            created_at=datetime.now(timezone.utc),
        )
        reel_id = db.insert_reel(reel)
        if reel_id is None:
            continue

        # Step 2: Download locally
        local_path = downloader.download_video(apify_reel.video_url, apify_reel.shortcode)
        if not local_path:
            logger.warning("Download failed for {} — skipping", apify_reel.shortcode)
            db.mark_failed(reel_id)
            continue

        db.update_reel(
            reel_id,
            status=ReelStatus.DOWNLOADED,
            local_video_path=local_path,
        )

        # Step 3: Upload to Supabase Storage → get public CDN URL
        public_url = storage_service.upload_video(local_path, apify_reel.shortcode)
        if not public_url:
            logger.warning(
                "Supabase upload failed for {} — skipping", apify_reel.shortcode
            )
            db.mark_failed(reel_id)
            continue

        # Step 4: Generate caption
        caption = caption_service.generate_caption(
            original_caption=apify_reel.caption_original,
            creator_username=apify_reel.creator_username,
        )

        # Step 5: Mark as CAPTIONED with all metadata
        db.update_reel(
            reel_id,
            status=ReelStatus.CAPTIONED,
            video_public_url=public_url,
            caption_generated=caption,
        )
        logger.info(
            "✅ Processed reel {} from @{}", apify_reel.shortcode, creator
        )
