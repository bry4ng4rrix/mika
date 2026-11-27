from typing import Annotated

from fastapi import APIRouter, Query

from app.api.responses import PROTECTED, error_responses
from app.core.dependencies import ClientIP, DbSession, require_permission
from app.core.permissions import PermissionCode as P
from app.models import User
from app.schemas.common import Page
from app.schemas.reservation import ReservationFilters, ReservationRead, ReservationUpdate
from app.services import reservation_service

router = APIRouter(prefix="/reservations", tags=["Réservations"], responses=PROTECTED)


@router.get("", response_model=Page[ReservationRead], summary="Lister les réservations")
def list_reservations(
    db: DbSession,
    filters: Annotated[ReservationFilters, Query()],
    current_user: Annotated[User, require_permission(P.RESERVATION_VIEW)],
):
    """Un VENDEUR ne voit que celles de son bar. Tri possible : `reserved_for`, `created_at`."""
    return reservation_service.list_reservations(db, current_user, filters)


@router.get(
    "/{reservation_id}",
    response_model=ReservationRead,
    summary="Détail d'une réservation",
    responses=error_responses(404),
)
def get_reservation(
    reservation_id: int,
    db: DbSession,
    current_user: Annotated[User, require_permission(P.RESERVATION_VIEW)],
):
    """Retourne une réservation du bar de l'utilisateur (tous les bars pour un ADMIN)."""
    return reservation_service.get_reservation(db, current_user, reservation_id)


@router.patch(
    "/{reservation_id}",
    response_model=ReservationRead,
    summary="Confirmer ou annuler une réservation",
    responses=error_responses(404),
)
def update_reservation(
    reservation_id: int,
    data: ReservationUpdate,
    db: DbSession,
    ip_address: ClientIP,
    current_user: Annotated[User, require_permission(P.RESERVATION_UPDATE)],
):
    """Change le statut : `PENDING`, `CONFIRMED` ou `CANCELLED`. Tracé dans l'audit."""
    return reservation_service.update_status(db, current_user, reservation_id, data, ip_address)
