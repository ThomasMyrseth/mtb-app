import logging
from typing import List, Dict

from sqlalchemy import select, text
from sqlalchemy.orm import Session

from .schema import UserSchema, UserSearchResultSchema, UserStatsSchema
from .database import User


def getUser(session: Session, userid: str) -> UserSchema | None:
    row = session.execute(select(User).where(User.id == userid)).scalar_one_or_none()
    return UserSchema.model_validate(row) if row else None


def get_all_users(session: Session, limit: int = 100) -> list[UserSchema]:
    rows = session.execute(select(User).limit(limit)).scalars().all()
    return [UserSchema.model_validate(row) for row in rows]


def getUserByEmail(session: Session, email: str) -> UserSchema | None:
    row = session.execute(select(User).where(User.email == email)).scalar_one_or_none()
    return UserSchema.model_validate(row) if row else None


def search_users(session: Session, user_name: str, limit: int = 20) -> list[UserSearchResultSchema]:
    rows = session.execute(
        text("""
            SELECT id, firstname, lastname
            FROM users
            WHERE fullname ILIKE '%' || :user_name || '%'
            ORDER BY similarity(fullname, :user_name) DESC
            LIMIT :limit
        """),
        {"user_name": user_name, "limit": limit}
    ).mappings().all()

    return [UserSchema.model_validate(row) for row in rows]


def getUsersStats(session: Session, user_ids: List[str]) -> List[UserStatsSchema]:
    try:
        user_rows = session.execute(
            select(User.id, User.total_rides, User.yearly_rides)
            .where(User.id.in_(user_ids))
        ).mappings().all()

        stats_map: Dict[str, dict] = {
            str(row['id']): {
                'user_id': row['id'],
                'total_rides': row['total_rides'],
                'yearly_rides': row['yearly_rides'],
                'streak': 0,
            }
            for row in user_rows
        }

        streak_rows = session.execute(text("""
            WITH ride_dates AS (
                SELECT user_id, DATE(started_at AT TIME ZONE 'UTC') AS ride_date
                FROM ride
                WHERE user_id = ANY(CAST(:user_ids AS uuid[]))
                  AND started_at IS NOT NULL
                GROUP BY user_id, ride_date
            ),
            gaps AS (
                SELECT user_id, ride_date,
                       ride_date - LAG(ride_date) OVER (
                           PARTITION BY user_id ORDER BY ride_date
                       ) AS gap
                FROM ride_dates
            ),
            groups AS (
                SELECT user_id, ride_date,
                       SUM(CASE WHEN gap = 1 THEN 0 ELSE 1 END) OVER (
                           PARTITION BY user_id ORDER BY ride_date
                       ) AS grp
                FROM gaps
            ),
            streak_lengths AS (
                SELECT user_id, grp, COUNT(*) AS streak_len, MAX(ride_date) AS last_date
                FROM groups
                GROUP BY user_id, grp
            )
            SELECT user_id, streak_len AS streak
            FROM streak_lengths
            WHERE last_date >= CURRENT_DATE - INTERVAL '1 day'
        """), {"user_ids": user_ids}).mappings().all()

        for row in streak_rows:
            user_id = str(row['user_id'])
            if user_id in stats_map:
                stats_map[user_id]['streak'] = row['streak']

        return [UserStatsSchema.model_validate(stats) for stats in stats_map.values()]

    except Exception as e:
        logging.error(f"Error fetching stats for users {user_ids}: {e}")
        return []
