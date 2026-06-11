"""Load creator usernames from a CSV file."""
import csv
from pathlib import Path

from loguru import logger


def load_creators(csv_path: str) -> list[str]:
    """
    Read creator usernames from a CSV file with a 'username' header column.

    Returns:
        List of non-empty, stripped usernames.

    Raises:
        FileNotFoundError: If the CSV file does not exist.
    """
    path = Path(csv_path)
    if not path.exists():
        raise FileNotFoundError(f"Creators CSV not found: {csv_path}")

    creators: list[str] = []
    with open(path, newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            username = row.get("username", "").strip()
            if username:
                creators.append(username)

    logger.info("Loaded {} creators from {}", len(creators), csv_path)
    return creators
