"""Réservations : envoyées depuis la page publique, confirmées ou annulées par le bar.

Isolation : un VENDEUR ne voit et ne traite que les réservations de son bar.
"""

from sqlalchemy.orm import Session

from app.core.exceptions import NotFoundError
from app.models import Reservation, User
from app.repositories import reservation_repository
from app.repositories.base import PageResult
from app.schemas.reservation import ReservationFilters, ReservationRead, ReservationUpdate
from app.services import audit_service, store_access


def list_reservations(db: Session, user: User, filters: ReservationFilters) -> PageResult[Reservation]:
    store_id = store_access.visible_store_id(user, filters.store_id)
    return reservation_repository.list_reservations(db, filters.model_copy(update={"store_id": store_id}))


def get_reservation(db: Session, user: User, reservation_id: int) -> Reservation:
    reservation = db.get(Reservation, reservation_id)
    if reservation is None:
        raise NotFoundError(f"Réservation {reservation_id} introuvable")
    store_access.ensure_store_access(user, reservation.store_id)
    return reservation


def update_status(
    db: Session, user: User, reservation_id: int, data: ReservationUpdate, ip_address: str | None = None
) -> Reservation:
    reservation = get_reservation(db, user, reservation_id)
    if reservation.status == data.status:
        return reservation
    old_data = audit_service.snapshot(ReservationRead, reservation)
    reservation.status = data.status
    db.flush()
    audit_service.record(
        db,
        user_id=user.id,
        action="reservation.update",
        entity_type="reservation",
        entity_id=reservation.id,
        old_data=old_data,
        new_data=audit_service.snapshot(ReservationRead, reservation),
        ip_address=ip_address,
    )
    db.commit()
    return reservation
