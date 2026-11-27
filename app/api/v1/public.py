"""Routes publiques, sans authentification : utilisées par l'application des clients du bar.

En production, nginx limite le nombre de réservations par adresse IP (deploy/nginx.conf).
"""

from typing import Annotated

from fastapi import APIRouter, Query, status

from app.api.responses import error_responses
from app.core.dependencies import ClientIP, DbSession
from app.schemas.common import Page, Pagination
from app.schemas.public import PublicEvent, PublicInfo, PublicReservationCreate, PublicReservationRead
from app.services import public_service

router = APIRouter(prefix="/public", tags=["Page publique"], responses=error_responses(422))


@router.get("/info", response_model=PublicInfo, summary="Le bar et ses adresses")
def get_info(db: DbSession):
    """Nom, logo et contacts de la société, et la liste des bars ouverts (sans le Stock Local)."""
    return public_service.get_info(db)


@router.get("/events", response_model=Page[PublicEvent], summary="Événements à venir")
def list_events(db: DbSession, pagination: Annotated[Pagination, Query()]):
    """Événements publiés et pas encore terminés, du plus proche au plus lointain."""
    return public_service.list_events(db, pagination.page, pagination.page_size)


@router.get(
    "/events/{event_id}",
    response_model=PublicEvent,
    summary="Détail d'un événement",
    responses=error_responses(404),
)
def get_event(event_id: int, db: DbSession):
    """Un événement publié d'un bar ouvert."""
    return public_service.get_event(db, event_id)


@router.post(
    "/reservations",
    response_model=PublicReservationRead,
    status_code=status.HTTP_201_CREATED,
    summary="Demander une réservation",
    responses=error_responses(400, 404),
)
def create_reservation(data: PublicReservationCreate, db: DbSession, ip_address: ClientIP):
    """La demande est enregistrée « en attente » : le bar rappelle le client pour la confirmer.
    La date porte son fuseau horaire et doit être à venir (un an maximum)."""
    return public_service.create_reservation(db, data, ip_address)
