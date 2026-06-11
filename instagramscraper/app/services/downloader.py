"""Download reel MP4 files to a local directory for archival."""
from __future__ import annotations

from pathlib import Path

import httpx
from loguru import logger


class Downloader:
    """Downloads video files from URLs and saves them locally."""

    def __init__(self, downloads_dir: str = "downloads") -> None:
        self._dir = Path(downloads_dir)
        self._dir.mkdir(parents=True, exist_ok=True)

    def download_video(self, video_url: str, shortcode: str) -> str | None:
        """
        Download an MP4 from video_url → downloads/<shortcode>.mp4.

        Returns the local file path on success, or None on failure.
        Skips download if the file already exists (idempotent).
        """
        dest = self._dir / f"{shortcode}.mp4"

        if dest.exists():
            logger.debug("Video already downloaded: {}", dest)
            return str(dest)

        logger.info("Downloading video {} → {}", shortcode, dest)
        try:
            with httpx.stream(
                "GET", video_url, follow_redirects=True, timeout=120.0
            ) as resp:
                resp.raise_for_status()
                with open(dest, "wb") as f:
                    for chunk in resp.iter_bytes(chunk_size=8192):
                        f.write(chunk)
            logger.info("Saved {} ({} bytes)", dest, dest.stat().st_size)
            return str(dest)
        except Exception as exc:
            logger.error("Download failed for {}: {}", video_url, exc)
            if dest.exists():
                dest.unlink()  # remove partial file
            return None
