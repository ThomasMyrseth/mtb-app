import pytest
from unittest.mock import MagicMock, patch
from app.services.instagram_service import InstagramService


@pytest.fixture
def service():
    return InstagramService(user_id="123456789", access_token="test-token")


def test_publish_reel_happy_path(service):
    """Full publish flow: create container → poll FINISHED → publish."""
    create_resp = MagicMock()
    create_resp.json.return_value = {"id": "container_001"}
    create_resp.raise_for_status = MagicMock()

    status_resp = MagicMock()
    status_resp.json.return_value = {"status_code": "FINISHED"}
    status_resp.raise_for_status = MagicMock()

    publish_resp = MagicMock()
    publish_resp.json.return_value = {"id": "post_999"}
    publish_resp.raise_for_status = MagicMock()

    with patch.object(service._client, "post", side_effect=[create_resp, publish_resp]):
        with patch.object(service._client, "get", return_value=status_resp):
            post_id = service.publish_reel(
                video_url="https://test.supabase.co/storage/v1/object/public/instagram-repost/reels/ABC.mp4",
                caption="Shredding the gnar 🚵",
            )
    assert post_id == "post_999"


def test_publish_reel_returns_none_on_create_failure(service):
    with patch.object(service._client, "post", side_effect=Exception("network error")):
        result = service.publish_reel(
            video_url="https://test.supabase.co/storage/v1/object/public/instagram-repost/reels/ABC.mp4",
            caption="Test",
        )
    assert result is None


def test_poll_retries_until_finished(service):
    in_progress = MagicMock()
    in_progress.json.return_value = {"status_code": "IN_PROGRESS"}
    in_progress.raise_for_status = MagicMock()

    finished = MagicMock()
    finished.json.return_value = {"status_code": "FINISHED"}
    finished.raise_for_status = MagicMock()

    with patch.object(service._client, "get", side_effect=[in_progress, in_progress, finished]):
        with patch("time.sleep"):
            status = service._poll_container_status("container_001", max_retries=5)

    assert status == "FINISHED"


def test_poll_returns_timeout_when_exceeded(service):
    in_progress = MagicMock()
    in_progress.json.return_value = {"status_code": "IN_PROGRESS"}
    in_progress.raise_for_status = MagicMock()

    with patch.object(service._client, "get", return_value=in_progress):
        with patch("time.sleep"):
            status = service._poll_container_status("container_001", max_retries=2)

    assert status == "TIMEOUT"
