"""Instagram Graph API publishing service for reels.

Requires video_url to be a publicly accessible HTTPS URL.
Use the Supabase Storage URL (video_public_url from the DB) — not the local path.
"""
from __future__ import annotations

import time

import httpx
from loguru import logger


class InstagramService:
    """
    Publishes reels to Instagram using the official Graph API v19.0.

    Workflow:
      1. POST /{user-id}/media  → container_id
      2. Poll /{container_id}?fields=status_code until FINISHED
      3. POST /{user-id}/media_publish → post_id
    """

    _BASE = "https://graph.instagram.com/v19.0"
    _POLL_INTERVAL_SECONDS = 10
    _MAX_POLL_RETRIES = 30  # up to 5 minutes

    def __init__(self, user_id: str, access_token: str) -> None:
        self._user_id = user_id
        self._access_token = access_token
        self._client = httpx.Client(timeout=60.0)

    def publish_reel(self, video_url: str, caption: str) -> str | None:
        """
        Full publish flow.

        Args:
            video_url: Publicly accessible HTTPS URL (Supabase Storage CDN URL).
            caption: Caption text with hashtags and creator @mention.

        Returns:
            Instagram post ID on success, or None on failure.
        """
        container_id = self._create_media_container(video_url, caption)
        if not container_id:
            return None

        status = self._poll_container_status(container_id, self._MAX_POLL_RETRIES)
        if status != "FINISHED":
            logger.error(
                "Container {} did not finish (status={})", container_id, status
            )
            return None

        return self._publish_container(container_id)

    def _create_media_container(self, video_url: str, caption: str) -> str | None:
        """Step 1: Create a REELS media container."""
        url = f"{self._BASE}/{self._user_id}/media"
        payload = {
            "media_type": "REELS",
            "video_url": video_url,
            "caption": caption,
            "share_to_feed": True,
            "access_token": self._access_token,
        }
        try:
            resp = self._client.post(url, data=payload)
            if not resp.is_success:
                logger.error(
                    "Failed to create media container: {} — {}", resp.status_code, resp.text
                )
                return None
            container_id = resp.json()["id"]
            logger.info("Created media container: {}", container_id)
            return container_id
        except Exception as exc:
            logger.error("Failed to create media container: {}", exc)
            return None

    def _poll_container_status(self, container_id: str, max_retries: int) -> str:
        """
        Step 2: Poll until container status is FINISHED, ERROR, or timeout.

        Returns the final status string, or "TIMEOUT" if max_retries exceeded.
        """
        url = f"{self._BASE}/{container_id}"
        params = {"fields": "status_code", "access_token": self._access_token}

        for attempt in range(1, max_retries + 1):
            try:
                resp = self._client.get(url, params=params)
                resp.raise_for_status()
                status = resp.json().get("status_code", "UNKNOWN")
                logger.debug(
                    "Container {} status={} ({}/{})",
                    container_id, status, attempt, max_retries,
                )
                if status in ("FINISHED", "ERROR", "EXPIRED"):
                    return status
            except Exception as exc:
                logger.warning("Poll attempt {} failed: {}", attempt, exc)

            if attempt < max_retries:
                time.sleep(self._POLL_INTERVAL_SECONDS)

        logger.error("Container {} timed out after {} retries", container_id, max_retries)
        return "TIMEOUT"

    def _publish_container(self, container_id: str) -> str | None:
        """Step 3: Publish the finished media container."""
        url = f"{self._BASE}/{self._user_id}/media_publish"
        payload = {"creation_id": container_id, "access_token": self._access_token}
        try:
            resp = self._client.post(url, data=payload)
            resp.raise_for_status()
            post_id = resp.json()["id"]
            logger.info("Published post: {}", post_id)
            return post_id
        except Exception as exc:
            logger.error("Failed to publish container {}: {}", container_id, exc)
            return None

    def close(self) -> None:
        self._client.close()
