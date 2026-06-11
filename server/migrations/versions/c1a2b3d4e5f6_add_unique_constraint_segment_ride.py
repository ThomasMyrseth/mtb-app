"""add unique constraint to segment_ride

Revision ID: c1a2b3d4e5f6
Revises: f9da3b7edd17
Create Date: 2026-06-11 11:15:00.000000

"""
from typing import Sequence, Union

from alembic import op

revision: str = 'c1a2b3d4e5f6'
down_revision: Union[str, Sequence[str], None] = 'f9da3b7edd17'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_unique_constraint(
        'uq_segment_ride_segment_user_ride',
        'segment_ride',
        ['segment_id', 'user_id', 'ride_id']
    )


def downgrade() -> None:
    op.drop_constraint('uq_segment_ride_segment_user_ride', 'segment_ride', type_='unique')
