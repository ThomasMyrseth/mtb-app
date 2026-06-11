"""Shared pytest fixtures."""
import pytest


@pytest.fixture(autouse=True)
def clear_settings_cache():
    """Clear pydantic-settings lru_cache between tests to prevent env bleed."""
    from app.config import get_settings
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()
