"""Application configuration loaded from environment variables."""
from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """All configuration for the Singletrack MTB bot."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # Apify
    apify_api_token: str
    apify_actor_id: str = "apify/instagram-reel-scraper"

    # OpenAI
    openai_api_key: str
    openai_model: str = "gpt-4o-mini"

    # Instagram Graph API
    instagram_user_id: str
    instagram_access_token: str

    # Supabase Storage (same project as server/ — copy SUPABASE_URL and
    # SUPABASE_SERVICE_ROLE_KEY from server/.env)
    supabase_url: str
    supabase_service_role_key: str
    supabase_repost_bucket: str = "instagram-repost"

    # App
    db_path: str = "singletrack_bot.db"
    downloads_dir: str = "downloads"
    creators_csv: str = "creators.csv"
    queue_refill_threshold: int = 6
    reels_per_creator: int = 10
    creators_sample_size: int = 3
    post_now: bool = True  # If True, publish immediately instead of waiting for scheduler


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Return cached settings instance."""
    return Settings()
