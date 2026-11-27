"""Événements des bars : créés par l'ADMIN, visibles sur la page publique une fois publiés."""

import uuid
from datetime import UTC, datetime

from sqlalchemy.orm import Session

from app.core.exceptions import BusinessRuleError, InvalidImage, NotFoundError
from app.models import Event, Store, User
from app.repositories import event_repository
from app.repositories.base import PageResult
from app.schemas.event import EventCreate, EventFilters, EventRead, EventUpdate
from app.services import audit_service, store_access
from app.services.product_image_service import MAX_IMAGE_BYTES, image_extension, media_root

EVENTS_DIR = "events"


def get_bar(db: Session, store_id: int) -> Store:
    """Bar actif. Le Stock Local (réserve centrale) n'accueille ni événement ni réservation."""
    store = store_access.get_active_store(db, store_id)
    if store.is_central:
        raise BusinessRuleError("Le Stock Local n'est pas un bar : choisissez un bar", code="NOT_A_BAR")
    return store


def list_events(db: Session, filters: EventFilters) -> PageResult[Event]:
    return event_repository.list_events(db, filters, datetime.now(UTC))


def get_event(db: Session, event_id: int) -> Event:
    event = db.get(Event, event_id)
    if event is None:
        raise NotFoundError(f"Événement {event_id} introuvable")
    return event


def _record(
    db: Session, actor: User, action: str, event: Event, old_data: dict | None, ip: str | None
) -> None:
    new_data = audit_service.snapshot(EventRead, event) if action != "event.delete" else None
    audit_service.record(
        db,
        user_id=actor.id,
        action=action,
        entity_type="event",
        entity_id=event.id,
        old_data=old_data,
        new_data=new_data,
        ip_address=ip,
    )


def create_event(db: Session, actor: User, data: EventCreate, ip_address: str | None = None) -> Event:
    get_bar(db, data.store_id)
    event = Event(**data.model_dump())
    db.add(event)
    db.flush()
    _record(db, actor, "event.create", event, None, ip_address)
    db.commit()
    return event


def update_event(
    db: Session, actor: User, event_id: int, data: EventUpdate, ip_address: str | None = None
) -> Event:
    event = get_event(db, event_id)
    changes = data.changes()
    if changes.get("store_id", event.store_id) != event.store_id:
        get_bar(db, changes["store_id"])
    starts_at = changes.get("starts_at", event.starts_at)
    ends_at = changes.get("ends_at", event.ends_at)
    if ends_at is not None and ends_at <= starts_at:
        raise BusinessRuleError("La fin doit être après le début")

    old_data = audit_service.snapshot(EventRead, event)
    for field, value in changes.items():
        setattr(event, field, value)
    db.flush()
    _record(db, actor, "event.update", event, old_data, ip_address)
    db.commit()
    return event


def delete_event(db: Session, actor: User, event_id: int, ip_address: str | None = None) -> None:
    """Supprime l'événement et son affiche. Ses réservations sont conservées (sans événement)."""
    event = get_event(db, event_id)
    old_data, image_path = audit_service.snapshot(EventRead, event), event.image_path
    _record(db, actor, "event.delete", event, old_data, ip_address)
    db.delete(event)
    db.commit()
    if image_path:
        (media_root() / image_path).unlink(missing_ok=True)


def set_image(
    db: Session, actor: User, event_id: int, content: bytes, ip_address: str | None = None
) -> Event:
    """Remplace l'affiche (JPEG, PNG ou WebP, reconnue à son contenu)."""
    event = get_event(db, event_id)
    if not content:
        raise InvalidImage("Le fichier est vide")
    if len(content) > MAX_IMAGE_BYTES:
        raise InvalidImage(f"Affiche trop lourde : {MAX_IMAGE_BYTES // (1024 * 1024)} Mo maximum")

    relative = f"{EVENTS_DIR}/{uuid.uuid4().hex}.{image_extension(content)}"
    target = media_root() / relative
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(content)

    old_data, old_path = audit_service.snapshot(EventRead, event), event.image_path
    event.image_path = relative
    try:
        db.flush()
        _record(db, actor, "event.update", event, old_data, ip_address)
        db.commit()
    except Exception:
        target.unlink(missing_ok=True)  # pas de fichier orphelin si l'enregistrement échoue
        raise
    if old_path:
        (media_root() / old_path).unlink(missing_ok=True)
    return event
