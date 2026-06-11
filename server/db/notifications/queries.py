from sqlalchemy.orm import Session
from sqlalchemy import select
from .database import UserPushToken, Notification
import logging


def upsert_push_token(session: Session, user_id: str, user_email: str, token: str) -> None:
    existing = session.execute(
        select(UserPushToken).where(UserPushToken.token == token)
    ).scalar_one_or_none()

    if existing:
        existing.user_id = user_id
        existing.user_email = user_email
    else:
        session.add(UserPushToken(user_id=user_id, user_email=user_email, token=token))

    session.commit()


def get_tokens_for_user(session: Session, user_id: str) -> list[str]:
    rows = session.execute(
        select(UserPushToken.token).where(UserPushToken.user_id == user_id)
    ).scalars().all()
    return list(rows)


def get_all_push_tokens(session: Session) -> list[tuple[str, str]]:
    rows = session.execute(
        select(UserPushToken.user_id, UserPushToken.token)
    ).all()
    return [(str(r.user_id), r.token) for r in rows]


def insert_notification(session: Session, user_id: str, type: str, title: str, body: str, data_json: dict = None) -> None:
    try:
        session.add(Notification(
            user_id=user_id,
            type=type,
            title=title,
            body=body,
            data_json=data_json,
        ))
        session.commit()
    except Exception as e:
        session.rollback()
        logging.error(f"[notifications/queries.py] Failed to store notification: {e}")
