import pytest
from unittest.mock import MagicMock, patch
from app.services.caption_service import CaptionService


@pytest.fixture
def service():
    return CaptionService(api_key="test-key", model="gpt-4o-mini")


def test_generate_caption_returns_string(service):
    mock_response = MagicMock()
    mock_response.choices[0].message.content = (
        "Absolute carnage on the enduro track 🚵‍♂️🔥 "
        "Credit: @redbullbike — Built for riders always chasing the next trail 🚵 "
        "#MTB #enduro #mountainbike"
    )
    with patch.object(service._client.chat.completions, "create", return_value=mock_response):
        caption = service.generate_caption(
            original_caption="Shred session at whistler",
            creator_username="redbullbike",
        )
    assert "@redbullbike" in caption
    assert len(caption) > 0


def test_generate_caption_falls_back_on_error(service):
    with patch.object(
        service._client.chat.completions,
        "create",
        side_effect=Exception("API down"),
    ):
        caption = service.generate_caption(
            original_caption="original text",
            creator_username="bernard_kerr",
        )
    # Fallback must include creator credit
    assert "@bernard_kerr" in caption
