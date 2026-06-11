import uuid
from typing import Optional
from sqlalchemy.orm import Session
from sqlalchemy import select, text

from .database import Competition, CompetitionEntry
from .schema import CompetitionSchema, CompetitionWithEntriesSchema, MyCompetitionsSchema

_COMPETITION_LEADERBOARD_SQL = text("""
WITH ranked_entries AS (
    SELECT
        ce.id,
        ce.competition_id,
        ce.user_id,
        ce.start_time,
        ce.end_time,
        EXTRACT(EPOCH FROM (ce.end_time - ce.start_time)) * 1000 AS duration_ms,
        ROW_NUMBER() OVER (
            PARTITION BY ce.user_id
            ORDER BY EXTRACT(EPOCH FROM (ce.end_time - ce.start_time)) ASC
        ) AS user_entry_rank,
        ROW_NUMBER() OVER (
            ORDER BY EXTRACT(EPOCH FROM (ce.end_time - ce.start_time)) ASC
        ) AS global_rank
    FROM competition_entries ce
    WHERE ce.competition_id = CAST(:competition_id AS UUID)
),
best_entries AS (
    SELECT * FROM ranked_entries WHERE user_entry_rank = 1
),
top_entries AS (
    SELECT
        be.id,
        be.competition_id,
        be.user_id,
        be.start_time,
        be.end_time,
        be.duration_ms::int,
        be.global_rank::int,
        u.firstname,
        u.lastname,
        u.profile_image_url
    FROM best_entries be
    JOIN users u ON be.user_id = u.id
    ORDER BY be.global_rank ASC
    LIMIT 100
),
user_entry AS (
    SELECT
        be.id,
        be.competition_id,
        be.user_id,
        be.start_time,
        be.end_time,
        be.duration_ms::int,
        be.global_rank::int,
        u.firstname,
        u.lastname,
        u.profile_image_url
    FROM best_entries be
    JOIN users u ON be.user_id = u.id
    WHERE be.user_id = CAST(:user_id AS UUID)
    LIMIT 1
)
SELECT json_build_object(
    'entries', COALESCE((
        SELECT json_agg(row_to_json(te) ORDER BY (te).global_rank ASC)
        FROM top_entries te
    ), '[]'::json),
    'my_entry', (SELECT row_to_json(ue) FROM user_entry ue),
    'my_position', (SELECT global_rank FROM user_entry),
    'best_time_ms', (SELECT duration_ms FROM top_entries ORDER BY global_rank ASC LIMIT 1)
)
""")


def get_competition(
    db: Session,
    competition_id: uuid.UUID,
    requesting_user_id: str
) -> Optional[CompetitionWithEntriesSchema]:
    competition = db.execute(
        select(Competition).where(Competition.id == competition_id)
    ).scalar_one_or_none()
    if not competition:
        return None

    result = db.execute(
        _COMPETITION_LEADERBOARD_SQL,
        {'competition_id': str(competition_id), 'user_id': requesting_user_id}
    ).scalar()

    schema = CompetitionWithEntriesSchema.model_validate(competition)
    if result:
        schema.entries = result.get('entries', [])
        schema.my_entry = result.get('my_entry')
        schema.my_position = result.get('my_position')
        schema.best_time_ms = result.get('best_time_ms')
    return schema


def get_my_competitions(db: Session, user_id: str) -> MyCompetitionsSchema:
    created = db.execute(
        select(Competition).where(Competition.created_by == uuid.UUID(user_id))
    ).scalars().all()

    entered_competition_ids = db.execute(
        select(CompetitionEntry.competition_id)
        .where(CompetitionEntry.user_id == uuid.UUID(user_id))
        .distinct()
    ).scalars().all()

    entered = db.execute(
        select(Competition).where(Competition.id.in_(entered_competition_ids))
    ).scalars().all()

    return MyCompetitionsSchema(
        created=[CompetitionSchema.model_validate(c) for c in created],
        entered=[CompetitionSchema.model_validate(c) for c in entered],
    )
