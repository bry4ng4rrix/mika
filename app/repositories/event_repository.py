from datetime import datetime, timedelta

from sqlalchemy import ColumnElement, func, select
from sqlalchemy.orm import Session

from app.models import Event, Store
from app.repositories.base import PageResult, apply_sort, paginate, search_filter
from app.schemas.event import EventFilters

SORT_FIELDS = {"starts_at": Event.starts_at, "title": Event.title, "created_at": Event.created_at}

# Un événement sans heure de fin reste affiché jusqu'au lendemain matin de son début.
DEFAULT_DURATION = timedelta(hours=12)


def not_over(now: datetime) -> ColumnElement[bool]:
    return func.coalesce(Event.ends_at, Event.starts_at + DEFAULT_DURATION) >= now


def list_events(db: Session, filters: EventFilters, now: datetime) -> PageResult[Event]:
    stmt = select(Event)
    if filters.search:
        stmt = stmt.where(search_filter(filters.search, Event.title))
    if filters.store_id is not None:
        stmt = stmt.where(Event.store_id == filters.store_id)
    if filters.is_published is not None:
        stmt = stmt.where(Event.is_published == filters.is_published)
    if filters.upcoming is not None:
        stmt = stmt.where(not_over(now) if filters.upcoming else ~not_over(now))
    stmt = apply_sort(stmt, filters.sort, SORT_FIELDS, "starts_at", Event.id)
    return paginate(db, stmt, filters.page, filters.page_size)


def list_public_events(db: Session, now: datetime, page: int, page_size: int) -> PageResult[Event]:
    """Événements publiés, pas encore terminés, d'un bar actif : le plus proche d'abord."""
    stmt = (
        select(Event)
        .join(Event.store)
        .where(Event.is_published, Store.is_active, not_over(now))
        .order_by(Event.starts_at, Event.id)
    )
    return paginate(db, stmt, page, page_size)
