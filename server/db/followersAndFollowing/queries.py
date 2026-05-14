import logging
import uuid

from sqlalchemy.orm import Session
from sqlalchemy import select

from .database import Follow
from .schema import FollowSchema


def get_followers(session: Session, user_id: str) -> list[FollowSchema]:
    """Users who follow user_id."""
    rows = session.execute(
        select(Follow).where(Follow.user_being_followed == uuid.UUID(user_id))
    ).scalars().all()
    return [FollowSchema.model_validate(f) for f in rows]


def get_following(session: Session, user_id: str) -> list[FollowSchema]:
    """Users that user_id follows."""
    rows = session.execute(
        select(Follow).where(Follow.follows_user == uuid.UUID(user_id))
    ).scalars().all()
    return [FollowSchema.model_validate(f) for f in rows]


def follow(session: Session, follower_id: str, followee_id: str) -> FollowSchema:
    """Create a follow relationship: follower_id follows followee_id."""
    if follower_id == followee_id:
        raise ValueError("Users cannot follow themselves")

    existing = session.execute(
        select(Follow).where(
            Follow.follows_user == uuid.UUID(follower_id),
            Follow.user_being_followed == uuid.UUID(followee_id),
        )
    ).scalar_one_or_none()

    if existing:
        return FollowSchema.model_validate(existing)

    new_follow = Follow(
        follows_user=uuid.UUID(follower_id),
        user_being_followed=uuid.UUID(followee_id),
    )
    session.add(new_follow)
    session.commit()
    session.refresh(new_follow)
    logging.info(f"Created follow: {follower_id} -> {followee_id}")
    return FollowSchema.model_validate(new_follow)


def unfollow(session: Session, follower_id: str, followee_id: str) -> dict:
    """Remove a follow relationship."""
    existing = session.execute(
        select(Follow).where(
            Follow.follows_user == uuid.UUID(follower_id),
            Follow.user_being_followed == uuid.UUID(followee_id),
        )
    ).scalar_one_or_none()

    if not existing:
        return {"deleted": False}

    session.delete(existing)
    session.commit()
    logging.info(f"Removed follow: {follower_id} -> {followee_id}")
    return {"deleted": True}
