# instagramscraper/tests/test_apify_service.py
import pytest
from unittest.mock import patch, MagicMock
from app.services.apify_service import ApifyService, ApifyReel

MOCK_ITEMS = [
    {
        "shortCode": "ABC123",
        "url": "https://www.instagram.com/reel/ABC123/",
        "caption": "Sending it off the drop 🚵‍♂️",
        "ownerUsername": "redbullbike",
        "videoUrl": "https://cdn.apify.com/abc.mp4",
        "likesCount": 1200,
        "timestamp": "2024-06-01T12:00:00.000Z",
    },
    {
        "shortCode": "XYZ789",
        "url": "https://www.instagram.com/reel/XYZ789/",
        "caption": "",
        "ownerUsername": "redbullbike",
        "videoUrl": "https://cdn.apify.com/xyz.mp4",
        "likesCount": 800,
        "timestamp": "2024-06-02T09:00:00.000Z",
    },
]


@pytest.fixture
def service():
    return ApifyService(api_token="test-token", actor_id="apify/instagram-reel-scraper")


def test_parse_apify_items(service):
    reels = service._parse_items(MOCK_ITEMS)
    assert len(reels) == 2
    assert reels[0].shortcode == "ABC123"
    assert reels[0].creator_username == "redbullbike"
    assert reels[0].video_url == "https://cdn.apify.com/abc.mp4"
    assert reels[0].likes == 1200


def test_parse_skips_items_without_video_url(service):
    items = [
        {"shortCode": "NO_VID", "url": "https://ig.com/reel/NO_VID/",
         "caption": "cap", "ownerUsername": "x", "likesCount": 0,
         "timestamp": "2024-01-01T00:00:00.000Z"}
    ]
    reels = service._parse_items(items)
    assert len(reels) == 0


def test_scrape_reels_calls_apify(service):
    with patch.object(service, "_run_actor", return_value=MOCK_ITEMS):
        reels = service.scrape_reels("redbullbike", max_reels=5)
    assert len(reels) == 2
    assert all(isinstance(r, ApifyReel) for r in reels)
