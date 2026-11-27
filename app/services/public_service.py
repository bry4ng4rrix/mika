"""Page publique : informations du bar, événements publiés et demandes de réservation (sans compte).

Rien d'interne n'en sort : pas de prix d'achat, pas de stock, pas de liste de réservations.
"""

from datetime import UTC, datetime, timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.exceptions import BusinessRuleError, NotFoundError, StoreNotFound
from app.models import Event, Reservation, Store
from app.repositories import event_repository
from app.repositories.base import PageResult
from app.schemas.public import PublicBar, PublicInfo, PublicReservationCreate
from app.schemas.reservation import ReservationRead
from app.services import audit_service, company_service

MAX_BOOKING_AHEAD = timedelta(days=365)


def get_info(db: Session) -> PublicInfo:
    company = company_service.get_company(db)
    bars = db.scalars(select(Store).where(Store.is_active, ~Store.is_central).order_by(Store.name))
    return PublicInfo(
        name=company.name,
        logo_url=company.logo_url,
        phone=company.phone,
        email=company.email,
        address=company.address,
        city=company.city,
        bars=[PublicBar.model_validate(bar) for bar in bars],
    )


def list_events(db: Session, page: int, page_size: int) -> PageResult[Event]:
    return event_repository.list_public_events(db, datetime.now(UTC), page, page_size)


def get_event(db: Session, event_id: int) -> Event:
    event = db.get(Event, event_id)
    if event is None or not event.is_published or not event.store.is_active:
        raise NotFoundError("Événement introuvable")
    return event


def create_reservation(
    db: Session, data: PublicReservationCreate, ip_address: str | None = None
) -> Reservation:
    """Demande en attente : le bar la confirme ou l'annule ensuite."""
    store = db.get(Store, data.bar_id)
    if store is None or not store.is_active or store.is_central:
        raise StoreNotFound("Bar introuvable")
    now = datetime.now(UTC)
    if data.reserved_for <= now:
        raise BusinessRuleError("Choisissez une date et une heure à venir", code="RESERVATION_IN_PAST")
    if data.reserved_for > now + MAX_BOOKING_AHEAD:
        raise BusinessRuleError("Réservation possible jusqu'à un an à l'avance", code="RESERVATION_TOO_FAR")
    if data.event_id is not None:
        event = db.get(Event, data.event_id)
        if event is None or not event.is_published or event.store_id != store.id:
            raise NotFoundError("Événement introuvable")

    reservation = Reservation(store_id=store.id, **data.model_dump(exclude={"bar_id"}))
    db.add(reservation)
    db.flush()
    audit_service.record(
        db,
        user_id=None,
        action="reservation.create",
        entity_type="reservation",
        entity_id=reservation.id,
        new_data=audit_service.snapshot(ReservationRead, reservation),
        ip_address=ip_address,
    )
    db.commit()
    return reservation
