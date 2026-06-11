# instagramscraper/tests/test_tasks.py
from datetime import datetime, timezone
from unittest.mock import MagicMock, patch

import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.database import Database
from app.models.reel import Base, Reel, ReelStatus
from app.services.apify_service import ApifyReel
from app.tasks.scrape_task import check_and_refill_queue
from app.tasks.publish_task import publish_post


@pytest.fixture
def db():
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    Session = sessionmaker(bind=engine)
    database = Database(session_factory=Session)
    yield database
    Base.metadata.drop_all(engine)


def test_check_and_refill_skips_when_queue_full(db):
    """Should not call Apify when unpublished count >= threshold."""
    # Insert 10 captioned reels to fill the queue above threshold of 6
    for i in range(10):
        db.insert_reel(Reel(
            shortcode=f"FULL{i}",
            original_post_url=f"https://ig.com/reel/FULL{i}/",
            creator_username="redbullbike",
            caption_original="cap",
            video_url="https://cdn.apify.com/v.mp4",
            status=ReelStatus.CAPTIONED,
            created_at=datetime.now(timezone.utc),
        ))

    mock_apify = MagicMock()
    check_and_refill_queue(
        db=db,
        creators_csv="creators.csv",
        threshold=6,
        max_reels_per_creator=5,
        apify_service=mock_apify,
        downloader=MagicMock(),
        storage_service=MagicMock(),
        caption_service=MagicMock(),
    )
    mock_apify.scrape_reels.assert_not_called()


def test_check_and_refill_processes_new_reels(db):
    """Should scrape, download, upload, and caption when queue is low."""
    assert db.count_unpublished() == 0  # empty queue

    mock_apify = MagicMock()
    mock_apify.scrape_reels.return_value = [
        ApifyReel(
            shortcode="NEW1",
            original_post_url="https://ig.com/reel/NEW1/",
            creator_username="redbullbike",
            caption_original="Shred",
            video_url="https://cdn.apify.com/new1.mp4",
            likes=500,
            timestamp="2024-06-01T00:00:00Z",
        )
    ]

    mock_downloader = MagicMock()
    mock_downloader.download_video.return_value = "/downloads/NEW1.mp4"

    mock_storage = MagicMock()
    mock_storage.upload_video.return_value = (
        "https://proj.supabase.co/storage/v1/object/public/instagram-repost/reels/NEW1.mp4"
    )

    mock_caption = MagicMock()
    mock_caption.generate_caption.return_value = "Epic ride by @redbullbike 🚵 #MTB"

    with patch("app.tasks.scrape_task.load_creators", return_value=["redbullbike"]):
        check_and_refill_queue(
            db=db,
            creators_csv="creators.csv",
            threshold=6,
            max_reels_per_creator=5,
            apify_service=mock_apify,
            downloader=mock_downloader,
            storage_service=mock_storage,
            caption_service=mock_caption,
        )

    mock_apify.scrape_reels.assert_called_once_with("redbullbike", max_reels=5)
    mock_downloader.download_video.assert_called_once_with(
        "https://cdn.apify.com/new1.mp4", "NEW1"
    )
    mock_storage.upload_video.assert_called_once_with("/downloads/NEW1.mp4", "NEW1")
    mock_caption.generate_caption.assert_called_once()
    assert db.count_unpublished() == 1  # one new reel queued


def test_publish_post_marks_published(db):
    reel = Reel(
        shortcode="PUB1",
        original_post_url="https://ig.com/reel/PUB1/",
        creator_username="redbullbike",
        caption_original="cap",
        caption_generated="Generated cap @redbullbike #MTB",
        video_url="https://cdn.apify.com/pub1.mp4",
        video_public_url="https://proj.supabase.co/storage/v1/object/public/instagram-repost/reels/PUB1.mp4",
        status=ReelStatus.CAPTIONED,
        created_at=datetime.now(timezone.utc),
    )
    db.insert_reel(reel)
    queued = db.get_next_queued_reel()

    mock_ig = MagicMock()
    mock_ig.publish_reel.return_value = "ig_post_id_abc"

    publish_post(db=db, instagram_service=mock_ig)

    mock_ig.publish_reel.assert_called_once_with(
        video_url="https://proj.supabase.co/storage/v1/object/public/instagram-repost/reels/PUB1.mp4",
        caption="Generated cap @redbullbike #MTB",
    )
    updated = db.get_reel_by_id(queued.id)
    assert updated.status == ReelStatus.PUBLISHED
    assert updated.published_at is not None


def test_publish_post_marks_failed_when_instagram_returns_none(db):
    reel = Reel(
        shortcode="FAIL1",
        original_post_url="https://ig.com/reel/FAIL1/",
        creator_username="redbullbike",
        caption_original="cap",
        caption_generated="cap @redbullbike #MTB",
        video_url="https://cdn.apify.com/fail1.mp4",
        video_public_url="https://proj.supabase.co/storage/v1/object/public/instagram-repost/reels/FAIL1.mp4",
        status=ReelStatus.CAPTIONED,
        created_at=datetime.now(timezone.utc),
    )
    db.insert_reel(reel)

    mock_ig = MagicMock()
    mock_ig.publish_reel.return_value = None

    publish_post(db=db, instagram_service=mock_ig)

    queued = db.get_next_queued_reel()
    assert queued is None  # no longer in captioned status


def test_publish_post_does_nothing_when_queue_empty(db):
    mock_ig = MagicMock()
    publish_post(db=db, instagram_service=mock_ig)
    mock_ig.publish_reel.assert_not_called()
