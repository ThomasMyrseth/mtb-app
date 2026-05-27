# instagramscraper/tests/test_downloader.py
import pytest
from pathlib import Path
from unittest.mock import patch, MagicMock
from app.services.downloader import Downloader


@pytest.fixture
def downloader(tmp_path):
    return Downloader(downloads_dir=str(tmp_path))


def test_download_video_saves_file(downloader, tmp_path):
    mock_response = MagicMock()
    mock_response.status_code = 200
    mock_response.iter_bytes.return_value = [b"fake_video_data"]
    mock_response.__enter__ = lambda s: s
    mock_response.__exit__ = MagicMock(return_value=False)

    with patch("httpx.stream", return_value=mock_response):
        path = downloader.download_video("https://example.com/reel.mp4", "ABC123")

    assert path is not None
    assert Path(path).exists()
    assert Path(path).name == "ABC123.mp4"


def test_download_video_returns_none_on_error(downloader):
    with patch("httpx.stream", side_effect=Exception("network error")):
        path = downloader.download_video("https://example.com/reel.mp4", "FAIL")
    assert path is None


def test_download_skips_if_file_exists(downloader, tmp_path):
    existing = tmp_path / "EXISTS.mp4"
    existing.write_bytes(b"already here")
    path = downloader.download_video("https://example.com/reel.mp4", "EXISTS")
    assert path == str(existing)
