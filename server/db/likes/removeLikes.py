from .database import Like
from sqlalchemy.orm import Session
from db.rides.database import Ride
from sqlalchemy import delete, select, update
import logging
import traceback

def removeLikeFromPost(session: Session, ride_id: str, liked_by_user_id: str):
    try:
        session.execute(
            delete(Like).where(Like.ride_id == ride_id, Like.liked_by == liked_by_user_id)
        )
        session.execute(
            update(Ride).where(Ride.id == ride_id).values(likes=Ride.likes - 1)
        )
        session.commit()
        return session.execute(select(Ride).where(Ride.id == ride_id)).scalar_one()
    except Exception as e:
        session.rollback()
        logging.error(f"[removeLikes.py] Error details: {e}", exc_info=True)
        traceback.print_exc()
