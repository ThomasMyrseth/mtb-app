# instagramscraper/tests/test_database.py
from datetime import datetime, timezone
import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.database import Database
from app.models.reel import Base, Reel, ReelStatus


@pytest.fixture
def db():
    """In-memory SQLite DB for tests."""
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    Session = sessionmaker(bind=engine)
    database = Database(session_factory=Session)
    yield database
    Base.metadata.drop_all(engine)


def _make_reel(**kwargs) -> Reel:
    defaults = dict(
        shortcode="ABC",
        original_post_url="https://instagram.com/reel/ABC",
        creator_username="redbullbike",
        caption_original="shred",
        video_url="https://cdn.apify.com/v.mp4",
        status=ReelStatus.SCRAPED,
        created_at=datetime.now(timezone.utc),
        likes=0,
    )
    defaults.update(kwargs)
    return Reel(**defaults)


def test_insert_and_get_reel(db):
    reel = _make_reel()
    reel_id = db.insert_reel(reel)
    fetched = db.get_reel_by_id(reel_id)
    assert fetched is not None
    assert fetched.shortcode == "ABC"
    assert fetched.status == ReelStatus.SCRAPED


def test_duplicate_shortcode_ignored(db):
    reel = _make_reel(shortcode="DUP")
    id1 = db.insert_reel(reel)
    id2 = db.insert_reel(_make_reel(shortcode="DUP"))
    assert id1 is not None
    assert id2 is None  # duplicate ignored


def test_update_reel_status(db):
    reel_id = db.insert_reel(_make_reel(shortcode="UPD"))
    db.update_reel(reel_id, status=ReelStatus.DOWNLOADED, local_video_path="/dl/v.mp4")
    fetched = db.get_reel_by_id(reel_id)
    assert fetched.status == ReelStatus.DOWNLOADED
    assert fetched.local_video_path == "/dl/v.mp4"


def test_count_unpublished(db):
    for code in ["A", "B", "C"]:
        db.insert_reel(_make_reel(shortcode=code, status=ReelStatus.CAPTIONED))
    assert db.count_unpublished() == 3


def test_count_unpublished_excludes_published(db):
    db.insert_reel(_make_reel(shortcode="PUB", status=ReelStatus.PUBLISHED))
    db.insert_reel(_make_reel(shortcode="CAP", status=ReelStatus.CAPTIONED))
    assert db.count_unpublished() == 1


def test_get_next_queued_reel(db):
    db.insert_reel(_make_reel(shortcode="X", status=ReelStatus.CAPTIONED))
    db.insert_reel(_make_reel(shortcode="Y", status=ReelStatus.CAPTIONED))
    reel = db.get_next_queued_reel()
    assert reel is not None
    assert reel.shortcode in ("X", "Y")


def test_get_next_queued_reel_returns_none_when_empty(db):
    assert db.get_next_queued_reel() is None


def test_shortcode_exists(db):
    db.insert_reel(_make_reel(shortcode="EXISTS"))
    assert db.shortcode_exists("EXISTS") is True
    assert db.shortcode_exists("NOPE") is False


def test_mark_failed(db):
    reel_id = db.insert_reel(_make_reel(shortcode="FAIL"))
    db.mark_failed(reel_id)
    fetched = db.get_reel_by_id(reel_id)
    assert fetched.status == ReelStatus.FAILED
