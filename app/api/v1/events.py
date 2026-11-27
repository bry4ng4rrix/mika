from typing import Annotated

from fastapi import APIRouter, File, Query, UploadFile, status

from app.api.responses import PROTECTED, error_responses
from app.core.dependencies import ClientIP, DbSession, require_permission
from app.core.permissions import PermissionCode as P
from app.models import User
from app.schemas.common import Page
from app.schemas.event import EventCreate, EventFilters, EventRead, EventUpdate
from app.services import event_service
from app.services.product_image_service import MAX_IMAGE_BYTES

router = APIRouter(prefix="/events", tags=["Événements"], responses=PROTECTED)
Manager = Annotated[User, require_permission(P.EVENT_MANAGE)]


@router.get("", response_model=Page[EventRead], summary="Lister les événements")
def list_events(db: DbSession, filters: Annotated[EventFilters, Query()], _: Manager):
    """Tous les événements, publiés ou non. Tri possible : `starts_at`, `title`, `created_at`."""
    return event_service.list_events(db, filters)


@router.get(
    "/{event_id}", response_model=EventRead, summary="Détail d'un événement", responses=error_responses(404)
)
def get_event(event_id: int, db: DbSession, _: Manager):
    """Retourne un événement, publié ou non."""
    return event_service.get_event(db, event_id)


@router.post(
    "",
    response_model=EventRead,
    status_code=status.HTTP_201_CREATED,
    summary="Créer un événement",
    responses=error_responses(400, 404),
)
def create_event(data: EventCreate, db: DbSession, ip_address: ClientIP, current_user: Manager):
    """L'événement n'apparaît sur la page publique qu'avec `is_published = true`."""
    return event_service.create_event(db, current_user, data, ip_address)


@router.patch(
    "/{event_id}",
    response_model=EventRead,
    summary="Modifier ou publier un événement",
    responses=error_responses(400, 404),
)
def update_event(
    event_id: int, data: EventUpdate, db: DbSession, ip_address: ClientIP, current_user: Manager
):
    """Modification partielle. `is_published` publie ou retire l'événement de la page publique."""
    return event_service.update_event(db, current_user, event_id, data, ip_address)


@router.delete(
    "/{event_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Supprimer un événement",
    responses=error_responses(404),
)
def delete_event(event_id: int, db: DbSession, ip_address: ClientIP, current_user: Manager) -> None:
    """Supprime l'événement et son affiche ; les réservations liées sont conservées."""
    event_service.delete_event(db, current_user, event_id, ip_address)


@router.post(
    "/{event_id}/image",
    response_model=EventRead,
    summary="Envoyer l'affiche",
    responses=error_responses(400, 404),
)
def upload_image(
    event_id: int,
    file: Annotated[UploadFile, File(description="Affiche JPEG, PNG ou WebP (5 Mo maximum)")],
    db: DbSession,
    ip_address: ClientIP,
    current_user: Manager,
):
    """Remplace l'affiche, servie ensuite à l'adresse `image_url` (/media/events/...)."""
    content = file.file.read(MAX_IMAGE_BYTES + 1)
    return event_service.set_image(db, current_user, event_id, content, ip_address)
