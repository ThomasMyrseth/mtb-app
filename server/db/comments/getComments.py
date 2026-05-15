from sqlalchemy.orm import Session
from sqlalchemy import select
from schema import CommentSchema
from server.db.user.database import User
from .database import Comment
import logging
import traceback

def getCommentsFor(session :Session, ride_id :str):

    try:
        rows = session.execute(
            select(Comment, User)
            .join(User, Comment.user_id == User.id) 
            .where(Comment.ride_id == ride_id)
        ).all() 
        return [CommentSchema.model_validate(comment) for comment in rows]
    except Exception as e:
        logging.error(f"[getComments.py] Error details: {e}", exc_info=True)
        traceback.print_exc()
