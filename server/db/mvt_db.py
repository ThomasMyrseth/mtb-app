from typing import Optional
from db.pgClient import get_pg_connection


def query_mvt(sql: str, params: tuple) -> Optional[bytes]:
    """Run a query that returns a single ST_AsMVT bytea cell.
    Returns None for an empty tile (no features intersect the tile bbox)."""
    with get_pg_connection() as connection:
        with connection.cursor() as cursor:
            cursor.execute(sql, params)
            row = cursor.fetchone()
            if row and row[0]:
                return bytes(row[0])
    return None
