import os
from typing import Optional
import psycopg2

_DB_URL = (
    f"postgresql://postgres:{os.environ['SUPABASE_DB_PASSWORD']}"
    f"@db.qcjodpeyjaeaivvjbujv.supabase.co:5432/postgres"
    f"?sslmode=require"
)


def query_mvt(sql: str, params: tuple) ->  Optional[bytes]:
    """Run a query that returns a single ST_AsMVT bytea cell.
    Returns None for an empty tile (no features intersect the tile bbox)."""
    with psycopg2.connect(_DB_URL) as connection:
        with connection.cursor() as cursor:
            cursor.execute(sql, params)
            row = cursor.fetchone()
            if row and row[0]:
                return bytes(row[0])
    return None
