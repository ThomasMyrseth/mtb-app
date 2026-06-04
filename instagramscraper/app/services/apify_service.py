"""Apify Instagram Reel Scraper integration."""
from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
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

    def scrape_reels(self, username: str, max_reels: int = 10, max_age: int = 7) -> list[ApifyReel]:
        """
        Scrape reels for a given Instagram creator.

        Args:
            username: Instagram handle (no @).
            max_reels: Maximum number of reels to return.
            max_age: Maximum age of reels to return (in days).
        """
        logger.info("Scraping reels for @{} (max {}, max_age {})", username, max_reels, max_age)
        items = self._run_actor(username, max_reels, max_age)
        reels = self._parse_items(items, max_age)
        logger.info("Found {} reels for @{}", len(reels), username)
        return reels

    def _run_actor(self, username: str, max_reels: int, max_age: int) -> list[dict[str, Any]]:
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
            # Relative format: "N days" — actor also accepts "N weeks", "N months", or absolute YYYY-MM-DD
            "onlyPostsNewerThan": f"{max_age} days",
        }
        params = {"token": self._api_token}

        logger.debug("Calling Apify actor {} for @{}", self._actor_id, username)
        resp = self._client.post(url, json=payload, params=params, timeout=300.0)
        resp.raise_for_status()

        items: list[dict[str, Any]] = resp.json()
        logger.debug("Apify returned {} raw items for @{}", len(items), username)
        return items

    def _parse_items(self, items: list[dict[str, Any]], max_age: int) -> list[ApifyReel]:
        """Parse raw Apify response items into ApifyReel objects.

        Client-side age filter guards against Apify returning stale results
        even when onlyPostsNewerThan was passed in the request payload.
        """
        cutoff = datetime.now(tz=timezone.utc) - timedelta(days=max_age)
        reels: list[ApifyReel] = []
        for item in items:
            video_url = (item.get("videoUrl") or "").strip()
            shortcode = (item.get("shortCode") or "").strip()
            if not video_url or not shortcode:
                logger.debug("Skipping item — missing shortCode or videoUrl")
                continue

            raw_ts = item.get("timestamp", "")
            try:
                posted_at = datetime.fromisoformat(raw_ts.replace("Z", "+00:00"))
            except (ValueError, AttributeError):
                logger.warning("Skipping item {} — unparseable timestamp {!r}", shortcode, raw_ts)
                continue

            if posted_at < cutoff:
                logger.debug(
                    "Skipping item {} — posted {} is older than {} days",
                    shortcode,
                    posted_at.date(),
                    max_age,
                )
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
