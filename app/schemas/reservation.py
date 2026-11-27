from datetime import datetime

from pydantic import Field

from app.models.enums import ReservationStatus
from app.schemas.common import DateRangeQuery, DisplayStr, InputModel, ORMModel, PageQuery
from app.schemas.event import EventSummary
from app.schemas.store import StoreSummary


class ReservationRead(ORMModel):
    id: int
    store: StoreSummary
    event: EventSummary | None
    customer_name: DisplayStr
    phone: str
    party_size: int
    reserved_for: datetime
    note: DisplayStr | None
    status: ReservationStatus
    created_at: datetime
    updated_at: datetime


class ReservationUpdate(InputModel):
    status: ReservationStatus


class ReservationFilters(PageQuery, DateRangeQuery):
    """`date_from` / `date_to` portent sur la date réservée."""

    search: str | None = Field(None, max_length=100, description="Nom ou téléphone du client")
    store_id: int | None = None
    event_id: int | None = None
    status: ReservationStatus | None = None
