from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, scoped_session
import os

from .base import Base  # noqa: F401 — re-exported for convenience


class Database:
    def __init__(self):
        db_url = os.getenv('DATABASE_URL', 'sqlite:///users.db')
        self.engine = create_engine(db_url)
        self.session = scoped_session(sessionmaker(bind=self.engine))


db = Database()