"""PostgreSQL access: one small connection pool per worker process."""
import os
import threading
from contextlib import contextmanager

import psycopg2
from psycopg2.extras import RealDictCursor
from psycopg2.pool import ThreadedConnectionPool

_pool = None
_lock = threading.Lock()


def _get_pool():
    global _pool
    if _pool is None:
        with _lock:
            if _pool is None:
                dsn = os.environ.get("DATABASE_URL")
                if not dsn:
                    raise RuntimeError("DATABASE_URL is not set")
                _pool = ThreadedConnectionPool(
                    1,
                    int(os.environ.get("DB_POOL_MAX", "5")),
                    dsn,
                    connect_timeout=5,
                    cursor_factory=RealDictCursor,
                )
    return _pool


@contextmanager
def get_conn():
    """Yield a connection inside one transaction.

    Commits when the block finishes normally, rolls back on any exception
    (including ApiError raised to signal 400/403/409), then returns the
    connection to the pool.
    """
    pool = _get_pool()
    conn = pool.getconn()
    try:
        yield conn
        conn.commit()
    except Exception:
        try:
            conn.rollback()
        except Exception:
            pass
        raise
    finally:
        pool.putconn(conn)


def check_db():
    """Run SELECT 1; used by /api/health/db."""
    with get_conn() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT 1")
            cur.fetchone()


UniqueViolation = psycopg2.errors.UniqueViolation
