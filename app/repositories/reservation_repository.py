from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models import Reservation
from app.repositories.base import PageResult, apply_sort, date_range_filter, paginate, search_filter
from app.schemas.reservation import ReservationFilters

SORT_FIELDS = {"reserved_for": Reservation.reserved_for, "created_at": Reservation.created_at}


def list_reservations(db: Session, filters: ReservationFilters) -> PageResult[Reservation]:
    stmt = select(Reservation)
    if filters.search:
        stmt = stmt.where(search_filter(filters.search, Reservation.customer_name, Reservation.phone))
    if filters.store_id is not None:
        stmt = stmt.where(Reservation.store_id == filters.store_id)
    if filters.event_id is not None:
        stmt = stmt.where(Reservation.event_id == filters.event_id)
    if filters.status is not None:
        stmt = stmt.where(Reservation.status == filters.status)
    stmt = stmt.where(*date_range_filter(Reservation.reserved_for, filters.date_from, filters.date_to))
    stmt = apply_sort(stmt, filters.sort, SORT_FIELDS, "reserved_for", Reservation.id)
    return paginate(db, stmt, filters.page, filters.page_size)
