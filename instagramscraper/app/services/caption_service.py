"""Generate rewritten Instagram captions using OpenAI."""
from __future__ import annotations

from openai import OpenAI
from loguru import logger

_SYSTEM_PROMPT = """You are a social media manager for "Singletrack MTB" — an authentic
mountain bike community page. You repost the best MTB reels from top creators.

When writing captions:
- Keep it energetic, authentic, and concise (2-4 sentences max)
- Always credit the original creator with @mention
- Add 5-8 relevant MTB hashtags at the end
- Include one subtle, non-spammy CTA about the Singletrack MTB app
- Use trail/riding energy — not corporate speak
- 2-3 emojis max, placed naturally

CTA examples (rotate naturally):
- "Built for riders always chasing the next trail 🚵"
- "Track your rides with the Singletrack MTB app 📍"
- "Download Singletrack MTB to log trails like this 🗺️"
"""

_USER_PROMPT_TEMPLATE = """Original caption: {original_caption}

Creator: @{creator_username}

Write a new engaging caption that credits @{creator_username} and subtly promotes
the Singletrack MTB app. Keep it authentic and under 200 words."""


class CaptionService:
    """Generates captions for MTB reels using OpenAI."""

    def __init__(self, api_key: str, model: str = "gpt-4o-mini") -> None:
        self._client = OpenAI(api_key=api_key)
        self._model = model

    def generate_caption(self, original_caption: str, creator_username: str) -> str:
        """
        Generate a rewritten caption with creator credit and app CTA.
        Falls back to a minimal credit caption if OpenAI is unavailable.
        """
        prompt = _USER_PROMPT_TEMPLATE.format(
            original_caption=original_caption or "No caption",
            creator_username=creator_username,
        )
        try:
            response = self._client.chat.completions.create(
                model=self._model,
                messages=[
                    {"role": "system", "content": _SYSTEM_PROMPT},
                    {"role": "user", "content": prompt},
                ],
                max_completion_tokens=300,
                temperature=0.8,
            )
            caption = response.choices[0].message.content.strip()
            logger.info(
                "Generated caption for @{} ({} chars)", creator_username, len(caption)
            )
            return caption
        except Exception as exc:
            logger.error("OpenAI caption generation failed: {}", exc)
            return (
                f"🚵‍♂️ Incredible riding from @{creator_username}! "
                f"Built for riders always chasing the next trail. "
                f"#MTB #mountainbike #enduro #singletrack #trailriding"
            )
