from sqlalchemy.orm import Session
from .schema import CommentSchema
from .database import Comment
import logging
import traceback

def insertCommentFor(session :Session, ride_id :str, user_id: str, content: str, user_name: str) -> CommentSchema:
    try:
        comment = Comment(
            ride_id=ride_id,
            user_id=user_id,
            comment=content,
            user_name=user_name
        )
        session.add(comment)
        session.commit()
        session.refresh(comment)
        return CommentSchema.model_validate(comment)
    except Exception as e:
        logging.error(f"[insertComments.py] Error details: {e}", exc_info=True)
        traceback.print_exc()
