import os

from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, sessionmaker

# SQLite by default (zero setup). For PostgreSQL set, for example:
#   DATABASE_URL=postgresql+psycopg2://user:pass@localhost:5432/timely_bite
DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./timely_bite.db")

_args = {"check_same_thread": False} if DATABASE_URL.startswith("sqlite") else {}
engine = create_engine(DATABASE_URL, connect_args=_args)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


class Base(DeclarativeBase):
    pass


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
