"""Data Tier access: one SQLite connection per request, and database set-up."""
import os
import sqlite3

from flask import current_app, g

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCHEMA = os.path.join(ROOT, "database", "schema.sql")
SEED = os.path.join(ROOT, "database", "seed.sql")


def connect(path):
    conn = sqlite3.connect(path)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    return conn


def get_db():
    if "db" not in g:
        g.db = connect(current_app.config["DATABASE"])
    return g.db


def close_db(_exc=None):
    db = g.pop("db", None)
    if db is not None:
        db.close()


def init_db(path, with_seed=True):
    """Create (or recreate) all tables, then load the sample data."""
    conn = connect(path)
    with open(SCHEMA, encoding="utf-8") as f:
        conn.executescript(f.read())
    if with_seed:
        with open(SEED, encoding="utf-8") as f:
            conn.executescript(f.read())
    conn.commit()
    conn.close()
