from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
import os

from .base import Base  # noqa: F401 — re-exported for convenience


class Database:
    def __init__(self):
        db_url = os.getenv('DATABASE_URL', 'sqlite:///users.db')
        self.engine = create_engine(db_url)
        self.Session = sessionmaker(bind=self.engine)

    def get_session(self):
        return self.Session()