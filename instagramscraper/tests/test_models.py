# instagramscraper/tests/test_models.py
from app.models.reel import Reel, ReelStatus


def test_reel_status_values():
    assert ReelStatus.SCRAPED == "scraped"
    assert ReelStatus.DOWNLOADED == "downloaded"
    assert ReelStatus.CAPTIONED == "captioned"
    assert ReelStatus.SCHEDULED == "scheduled"
    assert ReelStatus.PUBLISHED == "published"
    assert ReelStatus.FAILED == "failed"


def test_reel_model_has_required_columns():
    """Verify the ORM model declares the expected columns."""
    columns = {c.key for c in Reel.__table__.columns}
    expected = {
        "id", "shortcode", "original_post_url", "creator_username",
        "caption_original", "caption_generated", "video_url",
        "video_public_url", "local_video_path", "status",
        "scheduled_for", "published_at", "created_at", "likes",
    }
    assert expected.issubset(columns)


def test_reel_shortcode_is_unique_constraint():
    from sqlalchemy import UniqueConstraint
    unique_constraints = {
        col.name
        for constraint in Reel.__table__.constraints
        for col in getattr(constraint, "columns", [])
        if isinstance(constraint, UniqueConstraint)
    }
    assert "shortcode" in unique_constraints
