import pytest
from pathlib import Path
from unittest.mock import MagicMock, patch
from app.services.supabase_storage import SupabaseStorageService


def test_upload_returns_public_url(tmp_path):
    video_file = tmp_path / "ABC123.mp4"
    video_file.write_bytes(b"fake video bytes")

    mock_client = MagicMock()
    mock_client.storage.from_.return_value.upload.return_value = MagicMock()
    mock_client.storage.from_.return_value.get_public_url.return_value = (
        "https://test.supabase.co/storage/v1/object/public/instagram-repost/reels/ABC123.mp4"
    )

    with patch("app.services.supabase_storage.create_client", return_value=mock_client):
        svc = SupabaseStorageService(
            supabase_url="https://test.supabase.co",
            service_role_key="test-key",
            bucket="instagram-repost",
        )
        url = svc.upload_video(str(video_file), "ABC123")

    assert url == "https://test.supabase.co/storage/v1/object/public/instagram-repost/reels/ABC123.mp4"


def test_upload_returns_none_on_error(tmp_path):
    video_file = tmp_path / "FAIL.mp4"
    video_file.write_bytes(b"data")

    mock_client = MagicMock()
    mock_client.storage.from_.return_value.upload.side_effect = Exception("storage error")

    with patch("app.services.supabase_storage.create_client", return_value=mock_client):
        svc = SupabaseStorageService(
            supabase_url="https://test.supabase.co",
            service_role_key="test-key",
            bucket="instagram-repost",
        )
        url = svc.upload_video(str(video_file), "FAIL")

    assert url is None


def test_upload_returns_none_if_file_missing():
    # No mocking needed — should fail before calling Supabase
    mock_client = MagicMock()
    with patch("app.services.supabase_storage.create_client", return_value=mock_client):
        svc = SupabaseStorageService(
            supabase_url="https://test.supabase.co",
            service_role_key="test-key",
            bucket="instagram-repost",
        )
        url = svc.upload_video("/nonexistent/path/NOPE.mp4", "NOPE")
    assert url is None
