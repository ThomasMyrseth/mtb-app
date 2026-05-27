"""Apify Instagram Reel Scraper integration."""
from __future__ import annotations

from dataclasses import dataclass
from typing import Any

import httpx
from loguru import logger


@dataclass
class ApifyReel:
    """Raw reel data returned by Apify before DB persistence."""

    shortcode: str
    original_post_url: str
    creator_username: str
    caption_original: str
    video_url: str
    likes: int
    timestamp: str


class ApifyService:
    """Runs the Apify Instagram reel scraper actor and parses results."""

    _BASE_URL = "https://api.apify.com/v2"

    def __init__(self, api_token: str, actor_id: str) -> None:
        self._api_token = api_token
        self._actor_id = actor_id
        self._client = httpx.Client(timeout=120.0)

    def scrape_reels(self, username: str, max_reels: int = 10) -> list[ApifyReel]:
        """
        Scrape reels for a given Instagram creator.

        Args:
            username: Instagram handle (no @).
            max_reels: Maximum number of reels to return.
        """
        logger.info("Scraping reels for @{} (max {})", username, max_reels)
        items = self._run_actor(username, max_reels)
        reels = self._parse_items(items)
        logger.info("Found {} reels for @{}", len(reels), username)
        return reels

    def _run_actor(self, username: str, max_reels: int) -> list[dict[str, Any]]:
        """
        Synchronously run the Apify actor and return dataset items.
        Uses the /run-sync-get-dataset-items endpoint (blocks until done).
        """
        actor_id_encoded = self._actor_id.replace("/", "~")
        url = (
            f"{self._BASE_URL}/acts/{actor_id_encoded}/run-sync-get-dataset-items"
        )
        payload = {
            "username": [username],
            "resultsLimit": max_reels,
            "reelsOnly": True,
        }
        params = {"token": self._api_token}

        logger.debug("Calling Apify actor {} for @{}", self._actor_id, username)
        resp = self._client.post(url, json=payload, params=params, timeout=300.0)
        resp.raise_for_status()

        items: list[dict[str, Any]] = resp.json()
        logger.debug("Apify returned {} raw items for @{}", len(items), username)
        return items

    def _parse_items(self, items: list[dict[str, Any]]) -> list[ApifyReel]:
        """Parse raw Apify response items into ApifyReel objects."""
        reels: list[ApifyReel] = []
        for item in items:
            video_url = (item.get("videoUrl") or "").strip()
            shortcode = (item.get("shortCode") or "").strip()
            if not video_url or not shortcode:
                logger.debug("Skipping item — missing shortCode or videoUrl")
                continue
            reels.append(
                ApifyReel(
                    shortcode=shortcode,
                    original_post_url=item.get("url", ""),
                    creator_username=item.get("ownerUsername", ""),
                    caption_original=item.get("caption", "") or "",
                    video_url=video_url,
                    likes=item.get("likesCount", 0) or 0,
                    timestamp=item.get("timestamp", ""),
                )
            )
        return reels

    def close(self) -> None:
        self._client.close()
