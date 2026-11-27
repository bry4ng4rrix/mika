from datetime import datetime
from typing import Annotated

from pydantic import AwareDatetime, BeforeValidator, Field, model_validator

from app.schemas.common import InputModel, ORMModel, PageQuery, UpdateModel, blank_to_none
from app.schemas.store import StoreSummary

# Titre et description gardent la casse saisie : la page publique les affiche tels quels.
Title = Annotated[str, Field(min_length=2, max_length=150, examples=["Soirée jazz live"])]
OptionalDescription = Annotated[str | None, BeforeValidator(blank_to_none), Field(max_length=5000)]


class EventSummary(ORMModel):
    id: int
    title: str
    starts_at: datetime


class EventRead(ORMModel):
    id: int
    store: StoreSummary
    title: str
    description: str | None
    starts_at: datetime
    ends_at: datetime | None
    image_url: str | None
    is_published: bool
    created_at: datetime
    updated_at: datetime


class EventCreate(InputModel):
    """Les dates portent leur fuseau horaire (ex. 2026-12-31T21:00:00+03:00)."""

    store_id: int
    title: Title
    description: OptionalDescription = None
    starts_at: AwareDatetime
    ends_at: AwareDatetime | None = None
    is_published: bool = False

    @model_validator(mode="after")
    def _check_dates(self):
        if self.ends_at is not None and self.ends_at <= self.starts_at:
            raise ValueError("La fin doit être après le début")
        return self


class EventUpdate(UpdateModel):
    NON_NULLABLE = ("store_id", "title", "starts_at", "is_published")

    store_id: int | None = None
    title: Title | None = None
    description: OptionalDescription = None
    starts_at: AwareDatetime | None = None
    ends_at: AwareDatetime | None = None
    is_published: bool | None = None


class EventFilters(PageQuery):
    search: str | None = Field(None, max_length=100)
    store_id: int | None = None
    is_published: bool | None = None
    upcoming: bool | None = Field(None, description="Vrai : événements pas encore terminés")
