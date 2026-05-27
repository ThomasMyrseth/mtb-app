"""Upload reel videos to Supabase Storage to get a stable public CDN URL.

The Instagram Graph API requires a publicly accessible HTTPS URL for reel uploads.
Supabase Storage provides this without needing a separate S3 bucket.

Prerequisites:
  - Bucket 'instagram-repost' created in the Supabase project with public read access.
  - SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY set in .env (same project as server/).
"""
from __future__ import annotations

from pathlib import Path

from loguru import logger
from supabase import create_client, Client


class SupabaseStorageService:
    """Uploads MP4 files to a Supabase Storage bucket and returns public URLs."""

    def __init__(
        self,
        supabase_url: str,
        service_role_key: str,
        bucket: str = "instagram-repost",
    ) -> None:
        self._client: Client = create_client(supabase_url, service_role_key)
        self._bucket = bucket

    def upload_video(self, local_path: str, shortcode: str) -> str | None:
        """
        Upload the MP4 at local_path to Supabase Storage as reels/<shortcode>.mp4.

        Returns:
            The public HTTPS URL of the uploaded video, or None on failure.
        """
        path = Path(local_path)
        if not path.exists():
            logger.error("Cannot upload — file not found: {}", local_path)
            return None

        storage_path = f"reels/{shortcode}.mp4"
        logger.info("Uploading {} to Supabase Storage at {}", shortcode, storage_path)

        try:
            with open(path, "rb") as f:
                self._client.storage.from_(self._bucket).upload(
                    path=storage_path,
                    file=f,
                    file_options={"content-type": "video/mp4", "upsert": "true"},
                )
            public_url: str = self._client.storage.from_(self._bucket).get_public_url(
                storage_path
            )
            logger.info("Uploaded {} → {}", shortcode, public_url)
            return public_url
        except Exception as exc:
            logger.error("Supabase Storage upload failed for {}: {}", shortcode, exc)
            return None
