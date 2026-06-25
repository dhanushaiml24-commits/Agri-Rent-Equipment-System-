import mysql.connector
from mysql.connector import pooling
from config import Config

# ── Connection Pool (like Uber's DB pool — reuse connections) ──
_pool = None

def get_pool():
    global _pool
    if _pool is None:
        _pool = pooling.MySQLConnectionPool(
            pool_name      = "kisanyantra_pool",
            pool_size      = 10,
            pool_reset_session = True,
            host           = Config.DB_HOST,
            user           = Config.DB_USER,
            password       = Config.DB_PASSWORD,
            database       = Config.DB_NAME,
            charset        = 'utf8mb4',
            collation      = 'utf8mb4_unicode_ci',
            autocommit     = False,
            time_zone      = '+05:30',
        )
    return _pool


def get_db():
    """Get a connection from the pool."""
    return get_pool().get_connection()


def query(sql, params=None, fetch='all', commit=False):
    """
    Run any SQL and return results.
    fetch = 'all' | 'one' | 'none'
    Returns dict rows (column names as keys).
    """
    conn   = None
    cursor = None
    try:
        conn   = get_db()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(sql, params or ())

        if fetch == 'all':
            result = cursor.fetchall()
        elif fetch == 'one':
            result = cursor.fetchone()
        else:
            result = cursor.lastrowid

        if commit:
            conn.commit()

        return result

    except mysql.connector.Error as e:
        if conn and commit:
            conn.rollback()
        raise e
    finally:
        if cursor: cursor.close()
        if conn:   conn.close()


def execute_many(sql, data_list):
    """Bulk insert / update."""
    conn   = None
    cursor = None
    try:
        conn   = get_db()
        cursor = conn.cursor()
        cursor.executemany(sql, data_list)
        conn.commit()
        return cursor.rowcount
    except mysql.connector.Error as e:
        if conn: conn.rollback()
        raise e
    finally:
        if cursor: cursor.close()
        if conn:   conn.close()