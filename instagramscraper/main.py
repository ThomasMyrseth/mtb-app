# instagramscraper/main.py
"""
Singletrack MTB Instagram Bot — Entry Point

APScheduler jobs:
  - publish_post at 10:00 UTC daily
  - publish_post at 18:00 UTC daily
  - check_and_refill_queue every 4 hours (at :05)
"""
import sys
from pathlib import Path

from apscheduler.schedulers.blocking import BlockingScheduler
from apscheduler.triggers.cron import CronTrigger
from loguru import logger

from app.config import get_settings
from app.database import Database, create_session_factory
from app.services.apify_service import ApifyService
from app.services.caption_service import CaptionService
from app.services.downloader import Downloader
from app.services.instagram_service import InstagramService
from app.services.supabase_storage import SupabaseStorageService
from app.tasks.publish_task import publish_post
from app.tasks.scrape_task import check_and_refill_queue


def _setup_logging() -> None:
    logger.remove()
    logger.add(
        sys.stdout,
        format="<green>{time:YYYY-MM-DD HH:mm:ss}</green> | <level>{level: <8}</level> | {message}",
        level="INFO",
    )
    logger.add(
        "singletrack_bot.log",
        rotation="10 MB",
        retention="14 days",
        level="DEBUG",
    )


def main() -> None:
    _setup_logging()
    settings = get_settings()

    Path(settings.downloads_dir).mkdir(parents=True, exist_ok=True)

    # DB — SQLite, separate from the server's Supabase PostgreSQL
    session_factory = create_session_factory(settings.db_path)
    db = Database(session_factory=session_factory)

    # Services
    apify_service = ApifyService(
        api_token=settings.apify_api_token,
        actor_id=settings.apify_actor_id,
    )
    downloader = Downloader(downloads_dir=settings.downloads_dir)
    storage_service = SupabaseStorageService(
        supabase_url=settings.supabase_url,
        service_role_key=settings.supabase_service_role_key,
        bucket=settings.supabase_repost_bucket,
    )
    caption_service = CaptionService(
        api_key=settings.openai_api_key,
        model=settings.openai_model,
    )
    instagram_service = InstagramService(
        user_id=settings.instagram_user_id,
        access_token=settings.instagram_access_token,
    )

    def _publish():
        publish_post(db=db, instagram_service=instagram_service)

    def _refill():
        check_and_refill_queue(
            db=db,
            creators_csv=settings.creators_csv,
            threshold=settings.queue_refill_threshold,
            max_reels_per_creator=settings.reels_per_creator,
            apify_service=apify_service,
            downloader=downloader,
            storage_service=storage_service,
            caption_service=caption_service,
            sample_size=settings.creators_sample_size,
        )

    scheduler = BlockingScheduler(timezone="UTC")
    scheduler.add_job(_publish, CronTrigger(hour=10, minute=0), id="publish_morning")
    scheduler.add_job(_publish, CronTrigger(hour=18, minute=0), id="publish_evening")
    scheduler.add_job(_publish, CronTrigger(hour=23, minute=0), id="publish_11pm")
    scheduler.add_job(
        _refill,
        CronTrigger(hour="*/6", minute=5),
        id="refill_queue",
    )

    logger.info("🚵 Singletrack MTB bot starting...")
    logger.info(
        "Jobs: publish@10:00, publish@18:00, publish@23:00, refill@every 6h | threshold={}",
        settings.queue_refill_threshold,
    )

    # Initial queue check on startup
    logger.info("Running initial queue check...")
    _refill()

    if settings.post_now:
        logger.info("POST_NOW enabled — publishing one post immediately.")
        _publish()

    logger.info("Scheduler started — waiting for next job trigger.")
    try:
        scheduler.start()
    except (KeyboardInterrupt, SystemExit):
        logger.info("Bot stopped.")
    finally:
        apify_service.close()
        instagram_service.close()


if __name__ == "__main__":
    main()
