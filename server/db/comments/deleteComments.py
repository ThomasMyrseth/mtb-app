from sqlalchemy.orm import Session
from .database import Comment
import logging
import traceback

def deleteComment(session: Session, comment_id :str, user_id: str) -> None:
    try:
        session.delete(session.query(Comment).filter(Comment.id == comment_id, Comment.user_id == user_id).first())
        session.commit()
    except Exception as e:
        logging.error(f"[deleteComments.py] Error details: {e}", exc_info=True)
        traceback.print_exc()
