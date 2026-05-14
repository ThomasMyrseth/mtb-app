from sqlalchemy.orm import Session
from sqlalchemy import select
from schema import CommentSchema
from .database import Comment
import logging
import traceback

def getCommentsFor(session :Session, ride_id :str):

    try:
        response = session.execute(
            select(Comment).where(Comment.ride_id == ride_id)
        ).scalars().all()
        return [CommentSchema.model_validate(comment) for comment in response]
    except Exception as e:
        logging.error(f"[getComments.py] Error details: {e}", exc_info=True)
        traceback.print_exc()
