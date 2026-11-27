"""Page publique du bar : schémas sans donnée interne (ni prix d'achat, ni stock, ni compte)."""

from datetime import datetime

from pydantic import AwareDatetime, BaseModel, Field

from app.models.enums import ReservationStatus
from app.schemas.common import DisplayStr, InputModel, OptionalUpperStr, ORMModel, Phone, UpperStr


class PublicBar(ORMModel):
    id: int
    name: DisplayStr
    address: DisplayStr | None
    phone: str | None


class PublicInfo(BaseModel):
    name: DisplayStr
    logo_url: str | None
    phone: str | None
    email: str | None
    address: DisplayStr | None
    city: DisplayStr | None
    bars: list[PublicBar]


class PublicEvent(ORMModel):
    id: int
    bar: PublicBar = Field(validation_alias="store")
    title: str
    description: str | None
    starts_at: datetime
    ends_at: datetime | None
    image_url: str | None


class PublicReservationCreate(InputModel):
    bar_id: int
    event_id: int | None = None
    customer_name: UpperStr = Field(min_length=2, max_length=150, examples=["Hery Rabe"])
    phone: Phone = Field(examples=["034 12 345 67"])
    party_size: int = Field(ge=1, le=50)
    reserved_for: AwareDatetime = Field(examples=["2026-12-31T21:00:00+03:00"])
    note: OptionalUpperStr = Field(None, max_length=500)


class PublicReservationRead(ORMModel):
    id: int
    bar: PublicBar = Field(validation_alias="store")
    event_id: int | None
    customer_name: DisplayStr
    party_size: int
    reserved_for: datetime
    status: ReservationStatus
