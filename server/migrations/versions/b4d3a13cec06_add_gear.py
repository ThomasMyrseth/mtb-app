"""add gear

Revision ID: b4d3a13cec06
Revises: 3e8f811758c3
Create Date: 2026-05-26 14:12:55.487743

"""
from typing import Sequence, Union

from alembic import op
import geoalchemy2
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = 'b4d3a13cec06'
down_revision: Union[str, Sequence[str], None] = '3e8f811758c3'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Upgrade schema — adjusted for idempotency (IF NOT EXISTS / IF EXISTS throughout)."""

    # ── Gear table ────────────────────────────────────────────────────────────
    op.execute(sa.text("""
        CREATE TABLE IF NOT EXISTS "Gear" (
            id UUID NOT NULL,
            created_at TIMESTAMP WITH TIME ZONE NOT NULL,
            owned_by UUID NOT NULL,
            name VARCHAR NOT NULL,
            description VARCHAR NOT NULL,
            type VARCHAR NOT NULL,
            brand VARCHAR NOT NULL,
            url VARCHAR NOT NULL,
            PRIMARY KEY (id),
            FOREIGN KEY (owned_by) REFERENCES users (id) ON DELETE CASCADE
        )
    """))

    # ── comments ──────────────────────────────────────────────────────────────
    op.alter_column('comments', 'comment',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('comments', 'user_name',
                    existing_type=sa.TEXT(), type_=sa.String(),
                    existing_nullable=True,
                    existing_server_default=sa.text("'unknown'::text"))
    op.create_index(op.f('ix_comments_ride_id'), 'comments', ['ride_id'],
                    unique=False, if_not_exists=True)
    op.execute(sa.text("ALTER TABLE comments DROP CONSTRAINT IF EXISTS comments_ride_id_fkey"))
    op.create_foreign_key(None, 'comments', 'ride', ['ride_id'], ['id'], ondelete='CASCADE')
    op.drop_table_comment('comments',
                          existing_comment='store all comments for a given ride created by a given user',
                          schema=None)

    # ── follows ───────────────────────────────────────────────────────────────
    op.alter_column('follows', 'user_being_followed',
                    existing_type=sa.UUID(), nullable=False,
                    existing_server_default=sa.text('gen_random_uuid()'))
    op.alter_column('follows', 'follows_user',
                    existing_type=sa.UUID(), nullable=False,
                    existing_server_default=sa.text('gen_random_uuid()'))
    op.execute(sa.text("ALTER TABLE follows DROP CONSTRAINT IF EXISTS follows_id_key"))
    op.create_index(op.f('ix_follows_follows_user'), 'follows', ['follows_user'],
                    unique=False, if_not_exists=True)
    op.create_index(op.f('ix_follows_user_being_followed'), 'follows', ['user_being_followed'],
                    unique=False, if_not_exists=True)
    op.drop_table_comment('follows',
                          existing_comment='Table showing who is following who',
                          schema=None)

    # ── likes ─────────────────────────────────────────────────────────────────
    op.alter_column('likes', 'liked_by', existing_type=sa.UUID(), nullable=False)
    op.alter_column('likes', 'ride_id', existing_type=sa.UUID(), nullable=False)
    op.execute(sa.text("ALTER TABLE likes DROP CONSTRAINT IF EXISTS likes_id_key"))
    op.create_index(op.f('ix_likes_ride_id'), 'likes', ['ride_id'],
                    unique=False, if_not_exists=True)
    op.execute(sa.text("ALTER TABLE likes DROP CONSTRAINT IF EXISTS likes_ride_id_fkey"))
    op.create_foreign_key(None, 'likes', 'ride', ['ride_id'], ['id'], ondelete='CASCADE')
    op.drop_table_comment('likes',
                          existing_comment='contains all the likes made by users to posts',
                          schema=None)

    # ── notifications ─────────────────────────────────────────────────────────
    op.alter_column('notifications', 'type',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=False)
    op.alter_column('notifications', 'title',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=False)
    op.alter_column('notifications', 'read_status',
                    existing_type=sa.BOOLEAN(), nullable=False,
                    existing_server_default=sa.text('false'))
    op.create_index(op.f('ix_notifications_user_id'), 'notifications', ['user_id'],
                    unique=False, if_not_exists=True)

    # ── questionnaires / questions ────────────────────────────────────────────
    op.alter_column('questionnaires', 'active',
                    existing_type=sa.BOOLEAN(), nullable=False,
                    existing_server_default=sa.text('true'))
    op.alter_column('questions', 'questionnaire_id',
                    existing_type=sa.UUID(), nullable=False)

    # ── ride ──────────────────────────────────────────────────────────────────
    op.execute(sa.text("ALTER TABLE ride ADD COLUMN IF NOT EXISTS bike_id UUID"))
    op.execute(sa.text("ALTER TABLE ride ADD COLUMN IF NOT EXISTS bike_name VARCHAR"))
    op.alter_column('ride', 'description',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('ride', 'location',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('ride', 'title',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('ride', 'is_public',
                    existing_type=sa.BOOLEAN(), nullable=False,
                    existing_server_default=sa.text('false'))
    op.alter_column('ride', 'started_at',
                    existing_type=postgresql.TIMESTAMP(timezone=True),
                    comment=None,
                    existing_comment='hen the user pressed record',
                    existing_nullable=True)
    op.alter_column('ride', 'ended_at',
                    existing_type=postgresql.TIMESTAMP(timezone=True),
                    comment=None,
                    existing_comment='when teh user pressed STOP',
                    existing_nullable=True)
    op.alter_column('ride', 'images',
                    existing_type=postgresql.ARRAY(sa.TEXT()),
                    type_=postgresql.ARRAY(sa.String()),
                    comment=None,
                    existing_comment='contains uris for all the images associated with a ride',
                    existing_nullable=True)
    op.alter_column('ride', 'laps',
                    existing_type=sa.SMALLINT(),
                    comment=None,
                    existing_comment='number of laps for this ride if bikeparkmode = true',
                    existing_nullable=True,
                    existing_server_default=sa.text("'0'::smallint"))
    op.execute(sa.text("ALTER TABLE ride DROP CONSTRAINT IF EXISTS ride_ride_id_key"))
    op.execute(sa.text("ALTER TABLE ride DROP CONSTRAINT IF EXISTS ride_ride_id_key1"))
    op.execute(sa.text("ALTER TABLE ride DROP CONSTRAINT IF EXISTS ride_ride_id_key2"))
    op.create_index('idx_ride_geom', 'ride', ['geom'],
                    unique=False, postgresql_using='gist', if_not_exists=True)
    op.create_index(op.f('ix_ride_created_at'), 'ride', ['created_at'],
                    unique=False, if_not_exists=True)
    op.create_index(op.f('ix_ride_is_public'), 'ride', ['is_public'],
                    unique=False, if_not_exists=True)
    op.create_index(op.f('ix_ride_started_at'), 'ride', ['started_at'],
                    unique=False, if_not_exists=True)
    op.create_index(op.f('ix_ride_user_id'), 'ride', ['user_id'],
                    unique=False, if_not_exists=True)
    op.execute(sa.text("ALTER TABLE ride DROP CONSTRAINT IF EXISTS ride_user_id_fkey"))
    op.create_foreign_key(None, 'ride', 'Gear', ['bike_id'], ['id'], ondelete='SET NULL')
    op.create_foreign_key(None, 'ride', 'users', ['user_id'], ['id'], ondelete='CASCADE')

    # ── ride_data ─────────────────────────────────────────────────────────────
    op.alter_column('ride_data', 'ride_id', existing_type=sa.UUID(), nullable=False)
    op.alter_column('ride_data', 'altitude_accuracy',
                    existing_type=sa.DOUBLE_PRECISION(precision=53),
                    comment=None,
                    existing_comment='gps accuracy in meters',
                    existing_nullable=True)
    op.alter_column('ride_data', 'heading',
                    existing_type=sa.REAL(),
                    type_=sa.Float(precision=24),
                    comment=None,
                    existing_comment='heading in degrees',
                    existing_nullable=True)
    op.alter_column('ride_data', 'speed',
                    existing_type=sa.REAL(),
                    type_=sa.Float(precision=24),
                    comment=None,
                    existing_comment='speed in m/s',
                    existing_nullable=True)
    op.alter_column('ride_data', 'true_heading',
                    existing_type=sa.DOUBLE_PRECISION(precision=53),
                    comment=None,
                    existing_comment='magnetic compass heading 0->360 degrees',
                    existing_nullable=True,
                    existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'heading_accuracy',
                    existing_type=sa.DOUBLE_PRECISION(precision=53),
                    comment=None,
                    existing_comment='compass accuracy in degrees, ie +-15 degrees',
                    existing_nullable=True)
    op.alter_column('ride_data', 'acceleration_x',
                    existing_type=sa.DOUBLE_PRECISION(precision=53),
                    comment=None,
                    existing_comment='acceleration in x axis m/s**2',
                    existing_nullable=True,
                    existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'acceleration_y',
                    existing_type=sa.DOUBLE_PRECISION(precision=53),
                    comment=None,
                    existing_comment='acceleration on y axis m/s**2',
                    existing_nullable=True,
                    existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'acceleration_z',
                    existing_type=sa.DOUBLE_PRECISION(precision=53),
                    comment=None,
                    existing_comment='acceleration on z axis m/s**2',
                    existing_nullable=True,
                    existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'horizontal_accuracy',
                    existing_type=sa.DOUBLE_PRECISION(precision=53),
                    comment=None,
                    existing_comment='measures the gps accuracy on the x-y plane in meters (for instance 20 meters accuracy)',
                    existing_nullable=True,
                    existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'vertical_accuracy',
                    existing_type=sa.DOUBLE_PRECISION(precision=53),
                    comment=None,
                    existing_comment='measures the gps altitude precision in meters',
                    existing_nullable=True,
                    existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'accuracy',
                    existing_type=sa.DOUBLE_PRECISION(precision=53),
                    comment=None,
                    existing_comment='hinestly dont knwo what this accuracy entails',
                    existing_nullable=True,
                    existing_server_default=sa.text("'-1'::double precision"))
    op.create_index(op.f('ix_ride_data_ride_id'), 'ride_data', ['ride_id'],
                    unique=False, if_not_exists=True)
    op.execute(sa.text("ALTER TABLE ride_data DROP CONSTRAINT IF EXISTS ride_data_ride_id_fkey"))
    op.create_foreign_key(None, 'ride_data', 'ride', ['ride_id'], ['id'], ondelete='CASCADE')
    op.drop_table_comment('ride_data', existing_comment='GPS points of the ride', schema=None)

    # ── rides_at_trails ───────────────────────────────────────────────────────
    op.alter_column('rides_at_trails', 'ride_id',
                    existing_type=sa.UUID(), nullable=False,
                    existing_server_default=sa.text('gen_random_uuid()'))
    op.alter_column('rides_at_trails', 'trail_id',
                    existing_type=sa.UUID(), nullable=False,
                    existing_server_default=sa.text('gen_random_uuid()'))
    op.create_index(op.f('ix_rides_at_trails_ride_id'), 'rides_at_trails', ['ride_id'],
                    unique=False, if_not_exists=True)
    op.create_index(op.f('ix_rides_at_trails_trail_id'), 'rides_at_trails', ['trail_id'],
                    unique=False, if_not_exists=True)
    op.execute(sa.text("ALTER TABLE rides_at_trails DROP CONSTRAINT IF EXISTS rides_at_trails_ride_id_fkey"))
    op.execute(sa.text("ALTER TABLE rides_at_trails DROP CONSTRAINT IF EXISTS rides_at_trails_trail_id_fkey"))
    op.create_foreign_key(None, 'rides_at_trails', 'ride', ['ride_id'], ['id'], ondelete='CASCADE')
    op.create_foreign_key(None, 'rides_at_trails', 'trails', ['trail_id'], ['id'], ondelete='CASCADE')
    op.drop_table_comment('rides_at_trails',
                          existing_comment='maps ride to trails, allowing one ride to take place over multiple trails',
                          schema=None)

    # ── trail_reviews ─────────────────────────────────────────────────────────
    op.alter_column('trail_reviews', 'difficulty',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('trail_reviews', 'review',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('trail_reviews', 'media_urls',
                    existing_type=postgresql.ARRAY(sa.TEXT()),
                    type_=postgresql.ARRAY(sa.String()),
                    existing_nullable=True)
    op.execute(sa.text("DROP INDEX IF EXISTS idx_trail_reviews_trail_id"))
    op.execute(sa.text("ALTER TABLE trail_reviews DROP CONSTRAINT IF EXISTS trail_reviews_trail_id_user_id_key"))
    op.create_index(op.f('ix_trail_reviews_trail_id'), 'trail_reviews', ['trail_id'],
                    unique=False, if_not_exists=True)
    op.create_index(op.f('ix_trail_reviews_user_id'), 'trail_reviews', ['user_id'],
                    unique=False, if_not_exists=True)
    op.execute(sa.text("ALTER TABLE trail_reviews DROP CONSTRAINT IF EXISTS trail_reviews_trail_id_fkey"))
    op.create_foreign_key(None, 'trail_reviews', 'trails', ['trail_id'], ['id'], ondelete='CASCADE')
    op.drop_table_comment('trail_reviews',
                          existing_comment='Stores ratings and difficulty votes for trails by users',
                          schema=None)

    # ── trails ────────────────────────────────────────────────────────────────
    op.alter_column('trails', 'name',
                    existing_type=sa.TEXT(), type_=sa.String(),
                    existing_nullable=True,
                    existing_server_default=sa.text("''::text"))
    op.alter_column('trails', 'description',
                    existing_type=sa.TEXT(), type_=sa.String(),
                    existing_nullable=True,
                    existing_server_default=sa.text("''::text"))
    op.alter_column('trails', 'style',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('trails', 'geom',
                    existing_type=geoalchemy2.types.Geometry(
                        dimension=2, from_text='ST_GeomFromEWKT', name='geometry',
                        _spatial_index_reflected=True),
                    type_=geoalchemy2.types.Geometry(
                        geometry_type='LINESTRING', srid=4326, dimension=2,
                        from_text='ST_GeomFromEWKT', name='geometry'),
                    existing_nullable=True)
    op.alter_column('trails', 'geom_z10',
                    existing_type=geoalchemy2.types.Geometry(
                        dimension=2, from_text='ST_GeomFromEWKT', name='geometry',
                        _spatial_index_reflected=True),
                    type_=geoalchemy2.types.Geometry(
                        geometry_type='LINESTRING', srid=4326, dimension=2,
                        from_text='ST_GeomFromEWKT', name='geometry'),
                    existing_nullable=True)
    op.alter_column('trails', 'geom_z14',
                    existing_type=geoalchemy2.types.Geometry(
                        dimension=2, from_text='ST_GeomFromEWKT', name='geometry',
                        _spatial_index_reflected=True),
                    type_=geoalchemy2.types.Geometry(
                        geometry_type='LINESTRING', srid=4326, dimension=2,
                        from_text='ST_GeomFromEWKT', name='geometry'),
                    existing_nullable=True)
    op.alter_column('trails', 'ride_count',
                    existing_type=sa.INTEGER(), nullable=False,
                    existing_server_default=sa.text('0'))
    op.execute(sa.text("DROP INDEX IF EXISTS idx_trails_geom_gist"))
    op.execute(sa.text("DROP INDEX IF EXISTS idx_trails_style"))
    op.execute(sa.text("DROP INDEX IF EXISTS trails_geom_geog_gix"))
    op.execute(sa.text("DROP INDEX IF EXISTS trails_geom_gist"))
    op.create_index('idx_trails_geom_geog', 'trails', ['geom_geog'],
                    unique=False, postgresql_using='gist', if_not_exists=True)
    op.drop_table_comment('trails',
                          existing_comment='contains gps data of all named trails available for the app',
                          schema=None)

    # ── user_push_tokens ──────────────────────────────────────────────────────
    op.alter_column('user_push_tokens', 'user_email',
                    existing_type=sa.TEXT(), type_=sa.String(), nullable=True)
    op.alter_column('user_push_tokens', 'token',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=False)
    op.create_index(op.f('ix_user_push_tokens_user_id'), 'user_push_tokens', ['user_id'],
                    unique=False, if_not_exists=True)
    op.execute(sa.text("ALTER TABLE user_push_tokens DROP CONSTRAINT IF EXISTS user_push_tokens_user_id_fkey"))
    op.create_foreign_key(None, 'user_push_tokens', 'users', ['user_id'], ['id'], ondelete='CASCADE')
    op.execute(sa.text("ALTER TABLE user_push_tokens DROP COLUMN IF EXISTS updated_at"))

    # ── users ─────────────────────────────────────────────────────────────────
    op.alter_column('users', 'email',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('users', 'nationality',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('users', 'profile_image_url',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('users', 'bio',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('users', 'location',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('users', 'apple_sub',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('users', 'fullname',
                    existing_type=sa.TEXT(), type_=sa.String(),
                    existing_nullable=True,
                    existing_server_default=sa.Computed(
                        "lower(TRIM(BOTH FROM ((firstname || ' '::text) || lastname)))",
                        persisted=True))
    op.alter_column('users', 'cover_image_url',
                    existing_type=sa.TEXT(), type_=sa.String(), existing_nullable=True)
    op.alter_column('users', 'unit_system',
                    existing_type=sa.TEXT(), type_=sa.String(),
                    existing_nullable=True,
                    existing_server_default=sa.text("'metric'::text"))
    op.alter_column('users', 'total_rides',
                    existing_type=sa.INTEGER(), nullable=False,
                    existing_server_default=sa.text('0'))
    op.alter_column('users', 'yearly_rides',
                    existing_type=sa.INTEGER(), nullable=False,
                    existing_server_default=sa.text('0'))
    op.execute(sa.text("DROP INDEX IF EXISTS idx_users_fullname"))
    op.create_index(op.f('ix_users_email'), 'users', ['email'],
                    unique=False, if_not_exists=True)
    op.drop_table_comment('users',
                          existing_comment='contains the profile info for each user',
                          schema=None)

    # ── waitlist ──────────────────────────────────────────────────────────────
    op.alter_column('waitlist', 'has_received_welcome_email',
                    existing_type=sa.BOOLEAN(), nullable=False,
                    existing_server_default=sa.text('false'))


def downgrade() -> None:
    """Downgrade schema."""
    # ### commands auto generated by Alembic - please adjust! ###
    op.alter_column('waitlist', 'has_received_welcome_email',
               existing_type=sa.BOOLEAN(),
               nullable=True,
               existing_server_default=sa.text('false'))
    op.create_table_comment(
        'users',
        'contains the profile info for each user',
        existing_comment=None,
        schema=None
    )
    op.drop_index(op.f('ix_users_email'), table_name='users')
    op.create_index(op.f('idx_users_fullname'), 'users', ['fullname'], unique=False, postgresql_ops={'fullname': 'gin_trgm_ops'}, postgresql_using='gin')
    op.alter_column('users', 'yearly_rides',
               existing_type=sa.INTEGER(),
               nullable=True,
               existing_server_default=sa.text('0'))
    op.alter_column('users', 'total_rides',
               existing_type=sa.INTEGER(),
               nullable=True,
               existing_server_default=sa.text('0'))
    op.alter_column('users', 'unit_system',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True,
               existing_server_default=sa.text("'metric'::text"))
    op.alter_column('users', 'cover_image_url',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.alter_column('users', 'fullname',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True,
               existing_server_default=sa.Computed("lower(TRIM(BOTH FROM ((firstname || ' '::text) || lastname)))", persisted=True))
    op.alter_column('users', 'apple_sub',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.alter_column('users', 'location',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.alter_column('users', 'bio',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.alter_column('users', 'profile_image_url',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.alter_column('users', 'nationality',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.alter_column('users', 'email',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.add_column('user_push_tokens', sa.Column('updated_at', postgresql.TIMESTAMP(timezone=True), server_default=sa.text('now()'), autoincrement=False, nullable=True))
    op.drop_constraint(None, 'user_push_tokens', type_='foreignkey')
    op.create_foreign_key(op.f('user_push_tokens_user_id_fkey'), 'user_push_tokens', 'users', ['user_id'], ['id'], referent_schema='auth', ondelete='CASCADE')
    op.drop_index(op.f('ix_user_push_tokens_user_id'), table_name='user_push_tokens')
    op.alter_column('user_push_tokens', 'token',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=False)
    op.alter_column('user_push_tokens', 'user_email',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               nullable=False)
    op.create_table_comment(
        'trails',
        'contains gps data of all named trails available for the app',
        existing_comment=None,
        schema=None
    )
    op.drop_index('idx_trails_geom_geog', table_name='trails', postgresql_using='gist')
    op.create_index(op.f('trails_geom_gist'), 'trails', ['geom'], unique=False, postgresql_using='gist')
    op.create_index(op.f('trails_geom_geog_gix'), 'trails', ['geom_geog'], unique=False, postgresql_using='gist')
    op.create_index(op.f('idx_trails_style'), 'trails', ['style'], unique=False)
    op.create_index(op.f('idx_trails_geom_gist'), 'trails', ['geom'], unique=False, postgresql_using='gist')
    op.alter_column('trails', 'ride_count',
               existing_type=sa.INTEGER(),
               nullable=True,
               existing_server_default=sa.text('0'))
    op.alter_column('trails', 'geom_z14',
               existing_type=geoalchemy2.types.Geometry(geometry_type='LINESTRING', srid=4326, dimension=2, from_text='ST_GeomFromEWKT', name='geometry'),
               type_=geoalchemy2.types.Geometry(dimension=2, from_text='ST_GeomFromEWKT', name='geometry', _spatial_index_reflected=True),
               existing_nullable=True)
    op.alter_column('trails', 'geom_z10',
               existing_type=geoalchemy2.types.Geometry(geometry_type='LINESTRING', srid=4326, dimension=2, from_text='ST_GeomFromEWKT', name='geometry'),
               type_=geoalchemy2.types.Geometry(dimension=2, from_text='ST_GeomFromEWKT', name='geometry', _spatial_index_reflected=True),
               existing_nullable=True)
    op.alter_column('trails', 'geom',
               existing_type=geoalchemy2.types.Geometry(geometry_type='LINESTRING', srid=4326, dimension=2, from_text='ST_GeomFromEWKT', name='geometry'),
               type_=geoalchemy2.types.Geometry(dimension=2, from_text='ST_GeomFromEWKT', name='geometry', _spatial_index_reflected=True),
               existing_nullable=True)
    op.alter_column('trails', 'style',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.alter_column('trails', 'description',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True,
               existing_server_default=sa.text("''::text"))
    op.alter_column('trails', 'name',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True,
               existing_server_default=sa.text("''::text"))
    op.create_table_comment(
        'trail_reviews',
        'Stores ratings and difficulty votes for trails by users',
        existing_comment=None,
        schema=None
    )
    op.drop_constraint(None, 'trail_reviews', type_='foreignkey')
    op.create_foreign_key(op.f('trail_reviews_trail_id_fkey'), 'trail_reviews', 'trails', ['trail_id'], ['id'], ondelete='SET NULL')
    op.drop_index(op.f('ix_trail_reviews_user_id'), table_name='trail_reviews')
    op.drop_index(op.f('ix_trail_reviews_trail_id'), table_name='trail_reviews')
    op.create_unique_constraint(op.f('trail_reviews_trail_id_user_id_key'), 'trail_reviews', ['trail_id', 'user_id'], postgresql_nulls_not_distinct=False)
    op.create_index(op.f('idx_trail_reviews_trail_id'), 'trail_reviews', ['trail_id'], unique=False)
    op.alter_column('trail_reviews', 'media_urls',
               existing_type=postgresql.ARRAY(sa.String()),
               type_=postgresql.ARRAY(sa.TEXT()),
               existing_nullable=True)
    op.alter_column('trail_reviews', 'review',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.alter_column('trail_reviews', 'difficulty',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.create_table_comment(
        'rides_at_trails',
        'maps ride to trails, allowing one ride to take place over multiple trails',
        existing_comment=None,
        schema=None
    )
    op.drop_constraint(None, 'rides_at_trails', type_='foreignkey')
    op.drop_constraint(None, 'rides_at_trails', type_='foreignkey')
    op.create_foreign_key(op.f('rides_at_trails_trail_id_fkey'), 'rides_at_trails', 'trails', ['trail_id'], ['id'], onupdate='CASCADE', ondelete='CASCADE')
    op.create_foreign_key(op.f('rides_at_trails_ride_id_fkey'), 'rides_at_trails', 'ride', ['ride_id'], ['id'], onupdate='CASCADE', ondelete='CASCADE')
    op.drop_index(op.f('ix_rides_at_trails_trail_id'), table_name='rides_at_trails')
    op.drop_index(op.f('ix_rides_at_trails_ride_id'), table_name='rides_at_trails')
    op.alter_column('rides_at_trails', 'trail_id',
               existing_type=sa.UUID(),
               nullable=True,
               existing_server_default=sa.text('gen_random_uuid()'))
    op.alter_column('rides_at_trails', 'ride_id',
               existing_type=sa.UUID(),
               nullable=True,
               existing_server_default=sa.text('gen_random_uuid()'))
    op.create_table_comment(
        'ride_data',
        'GPS points of the ride',
        existing_comment=None,
        schema=None
    )
    op.drop_constraint(None, 'ride_data', type_='foreignkey')
    op.create_foreign_key(op.f('ride_data_ride_id_fkey'), 'ride_data', 'ride', ['ride_id'], ['id'])
    op.drop_index(op.f('ix_ride_data_ride_id'), table_name='ride_data')
    op.alter_column('ride_data', 'accuracy',
               existing_type=sa.DOUBLE_PRECISION(precision=53),
               comment='hinestly dont knwo what this accuracy entails',
               existing_nullable=True,
               existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'vertical_accuracy',
               existing_type=sa.DOUBLE_PRECISION(precision=53),
               comment='measures the gps altitude precision in meters',
               existing_nullable=True,
               existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'horizontal_accuracy',
               existing_type=sa.DOUBLE_PRECISION(precision=53),
               comment='measures the gps accuracy on the x-y plane in meters (for instance 20 meters accuracy)',
               existing_nullable=True,
               existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'acceleration_z',
               existing_type=sa.DOUBLE_PRECISION(precision=53),
               comment='acceleration on z axis m/s**2',
               existing_nullable=True,
               existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'acceleration_y',
               existing_type=sa.DOUBLE_PRECISION(precision=53),
               comment='acceleration on y axis m/s**2',
               existing_nullable=True,
               existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'acceleration_x',
               existing_type=sa.DOUBLE_PRECISION(precision=53),
               comment='acceleration in x axis m/s**2',
               existing_nullable=True,
               existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'heading_accuracy',
               existing_type=sa.DOUBLE_PRECISION(precision=53),
               comment='compass accuracy in degrees, ie +-15 degrees',
               existing_nullable=True)
    op.alter_column('ride_data', 'true_heading',
               existing_type=sa.DOUBLE_PRECISION(precision=53),
               comment='magnetic compass heading 0->360 degrees',
               existing_nullable=True,
               existing_server_default=sa.text("'-1'::double precision"))
    op.alter_column('ride_data', 'speed',
               existing_type=sa.Float(precision=24),
               type_=sa.REAL(),
               comment='speed in m/s',
               existing_nullable=True)
    op.alter_column('ride_data', 'heading',
               existing_type=sa.Float(precision=24),
               type_=sa.REAL(),
               comment='heading in degrees',
               existing_nullable=True)
    op.alter_column('ride_data', 'altitude_accuracy',
               existing_type=sa.DOUBLE_PRECISION(precision=53),
               comment='gps accuracy in meters',
               existing_nullable=True)
    op.alter_column('ride_data', 'ride_id',
               existing_type=sa.UUID(),
               nullable=True)
    op.drop_constraint(None, 'ride', type_='foreignkey')
    op.drop_constraint(None, 'ride', type_='foreignkey')
    op.create_foreign_key(op.f('ride_user_id_fkey'), 'ride', 'users', ['user_id'], ['id'], ondelete='SET NULL')
    op.drop_index(op.f('ix_ride_user_id'), table_name='ride')
    op.drop_index(op.f('ix_ride_started_at'), table_name='ride')
    op.drop_index(op.f('ix_ride_is_public'), table_name='ride')
    op.drop_index(op.f('ix_ride_created_at'), table_name='ride')
    op.drop_index('idx_ride_geom', table_name='ride', postgresql_using='gist')
    op.create_unique_constraint(op.f('ride_ride_id_key2'), 'ride', ['id'], postgresql_nulls_not_distinct=False)
    op.create_unique_constraint(op.f('ride_ride_id_key1'), 'ride', ['id'], postgresql_nulls_not_distinct=False)
    op.create_unique_constraint(op.f('ride_ride_id_key'), 'ride', ['id'], postgresql_nulls_not_distinct=False)
    op.alter_column('ride', 'laps',
               existing_type=sa.SMALLINT(),
               comment='number of laps for this ride if bikeparkmode = true',
               existing_nullable=True,
               existing_server_default=sa.text("'0'::smallint"))
    op.alter_column('ride', 'images',
               existing_type=postgresql.ARRAY(sa.String()),
               type_=postgresql.ARRAY(sa.TEXT()),
               comment='contains uris for all the images associated with a ride',
               existing_nullable=True)
    op.alter_column('ride', 'ended_at',
               existing_type=postgresql.TIMESTAMP(timezone=True),
               comment='when teh user pressed STOP',
               existing_nullable=True)
    op.alter_column('ride', 'started_at',
               existing_type=postgresql.TIMESTAMP(timezone=True),
               comment='hen the user pressed record',
               existing_nullable=True)
    op.alter_column('ride', 'is_public',
               existing_type=sa.BOOLEAN(),
               nullable=True,
               existing_server_default=sa.text('false'))
    op.alter_column('ride', 'title',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.alter_column('ride', 'location',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.alter_column('ride', 'description',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.drop_column('ride', 'bike_name')
    op.drop_column('ride', 'bike_id')
    op.alter_column('questions', 'questionnaire_id',
               existing_type=sa.UUID(),
               nullable=True)
    op.alter_column('questionnaires', 'active',
               existing_type=sa.BOOLEAN(),
               nullable=True,
               existing_server_default=sa.text('true'))
    op.drop_index(op.f('ix_notifications_user_id'), table_name='notifications')
    op.alter_column('notifications', 'read_status',
               existing_type=sa.BOOLEAN(),
               nullable=True,
               existing_server_default=sa.text('false'))
    op.alter_column('notifications', 'title',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=False)
    op.alter_column('notifications', 'type',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=False)
    op.create_table_comment(
        'likes',
        'contains all the likes made by users to posts',
        existing_comment=None,
        schema=None
    )
    op.drop_constraint(None, 'likes', type_='foreignkey')
    op.create_foreign_key(op.f('likes_ride_id_fkey'), 'likes', 'ride', ['ride_id'], ['id'])
    op.drop_index(op.f('ix_likes_ride_id'), table_name='likes')
    op.create_unique_constraint(op.f('likes_id_key'), 'likes', ['id'], postgresql_nulls_not_distinct=False)
    op.alter_column('likes', 'ride_id',
               existing_type=sa.UUID(),
               nullable=True)
    op.alter_column('likes', 'liked_by',
               existing_type=sa.UUID(),
               nullable=True)
    op.create_table_comment(
        'follows',
        'Table showing who is following who',
        existing_comment=None,
        schema=None
    )
    op.drop_index(op.f('ix_follows_user_being_followed'), table_name='follows')
    op.drop_index(op.f('ix_follows_follows_user'), table_name='follows')
    op.create_unique_constraint(op.f('follows_id_key'), 'follows', ['id'], postgresql_nulls_not_distinct=False)
    op.alter_column('follows', 'follows_user',
               existing_type=sa.UUID(),
               nullable=True,
               existing_server_default=sa.text('gen_random_uuid()'))
    op.alter_column('follows', 'user_being_followed',
               existing_type=sa.UUID(),
               nullable=True,
               existing_server_default=sa.text('gen_random_uuid()'))
    op.create_table_comment(
        'comments',
        'store all comments for a given ride created by a given user',
        existing_comment=None,
        schema=None
    )
    op.drop_constraint(None, 'comments', type_='foreignkey')
    op.create_foreign_key(op.f('comments_ride_id_fkey'), 'comments', 'ride', ['ride_id'], ['id'], onupdate='CASCADE')
    op.drop_index(op.f('ix_comments_ride_id'), table_name='comments')
    op.alter_column('comments', 'user_name',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True,
               existing_server_default=sa.text("'unknown'::text"))
    op.alter_column('comments', 'comment',
               existing_type=sa.String(),
               type_=sa.TEXT(),
               existing_nullable=True)
    op.drop_table('Gear')
    # ### end Alembic commands ###
