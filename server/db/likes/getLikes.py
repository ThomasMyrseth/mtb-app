from sqlalchemy.orm import Session
from sqlalchemy import select
from .schema import LikeSchema
from .database import Like
import logging
import traceback

def getLikesFor(session :Session, ride_id :str):
    try:
        likes = session.execute(
            select(Like)
            .where(Like.ride_id == ride_id)
        ).scalars().all()
        return [LikeSchema.model_validate(like) for like in likes]
    except Exception as e:
        logging.error(f"[getLikes.py] Error details: {e}", exc_info=True)
        traceback.print_exc()
