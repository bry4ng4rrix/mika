from datetime import datetime

import sqlalchemy as sa
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.models.base import Base, TimestampMixin, UpperCaseString, enum_column
from app.models.enums import ReservationStatus
from app.models.event import Event
from app.models.store import Store


class Reservation(TimestampMixin, Base):
    """Réservation d'une table, envoyée par un client depuis la page publique (sans compte)."""

    __tablename__ = "reservations"
    __table_args__ = (sa.CheckConstraint("party_size > 0", name="party_size_positive"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    store_id: Mapped[int] = mapped_column(sa.ForeignKey("stores.id"), index=True)
    # L'événement supprimé ne supprime pas la réservation.
    event_id: Mapped[int | None] = mapped_column(sa.ForeignKey("events.id", ondelete="SET NULL"), index=True)
    customer_name: Mapped[str] = mapped_column(UpperCaseString(150))
    phone: Mapped[str] = mapped_column(sa.String(30))
    party_size: Mapped[int]
    reserved_for: Mapped[datetime] = mapped_column(sa.DateTime(timezone=True), index=True)
    note: Mapped[str | None] = mapped_column(UpperCaseString(500))
    status: Mapped[ReservationStatus] = mapped_column(
        enum_column(ReservationStatus),
        default=ReservationStatus.PENDING,
        server_default=ReservationStatus.PENDING.value,
        index=True,
    )

    store: Mapped[Store] = relationship(lazy="selectin")
    event: Mapped[Event | None] = relationship(lazy="selectin")
