# instagramscraper/tests/test_config.py
import pytest
from app.config import Settings


def test_settings_loads_from_env(monkeypatch):
    monkeypatch.setenv("APIFY_API_TOKEN", "test-apify")
    monkeypatch.setenv("OPENAI_API_KEY", "test-openai")
    monkeypatch.setenv("INSTAGRAM_USER_ID", "123456")
    monkeypatch.setenv("INSTAGRAM_ACCESS_TOKEN", "test-token")
    monkeypatch.setenv("SUPABASE_URL", "https://test.supabase.co")
    monkeypatch.setenv("SUPABASE_SERVICE_ROLE_KEY", "service-key")
    settings = Settings()
    assert settings.apify_api_token == "test-apify"
    assert settings.openai_api_key == "test-openai"
    assert settings.instagram_user_id == "123456"
    assert settings.queue_refill_threshold == 6  # default
    assert settings.supabase_url == "https://test.supabase.co"
    assert settings.supabase_repost_bucket == "instagram-repost"  # default


def test_settings_custom_threshold(monkeypatch):
    monkeypatch.setenv("APIFY_API_TOKEN", "t")
    monkeypatch.setenv("OPENAI_API_KEY", "t")
    monkeypatch.setenv("INSTAGRAM_USER_ID", "t")
    monkeypatch.setenv("INSTAGRAM_ACCESS_TOKEN", "t")
    monkeypatch.setenv("SUPABASE_URL", "https://test.supabase.co")
    monkeypatch.setenv("SUPABASE_SERVICE_ROLE_KEY", "k")
    monkeypatch.setenv("QUEUE_REFILL_THRESHOLD", "10")
    settings = Settings()
    assert settings.queue_refill_threshold == 10
