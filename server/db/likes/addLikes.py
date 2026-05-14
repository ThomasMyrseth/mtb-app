from .database import Like
from sqlalchemy.orm import Session
import logging
import traceback

def addLikeToPost(session: Session, ride_id: str, liked_by_user_id: str):
    try:
        like = Like(
            ride_id=ride_id,
            liked_by=liked_by_user_id
        )
        session.add(like)
        session.commit()
    except Exception as e:
        session.rollback()
        logging.error(f"[addLikes.py] Error details: {e}", exc_info=True)
        traceback.print_exc()

