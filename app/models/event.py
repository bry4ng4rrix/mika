from datetime import datetime

import sqlalchemy as sa
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.models.base import Base, TimestampMixin
from app.models.store import Store


class Event(TimestampMixin, Base):
    """Événement d'un bar (soirée, concert...), affiché sur la page publique une fois publié.

    Titre et description gardent la casse saisie : ils sont affichés tels quels au public.
    """

    __tablename__ = "events"
    __table_args__ = (sa.CheckConstraint("ends_at IS NULL OR ends_at > starts_at", name="ends_after_start"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    store_id: Mapped[int] = mapped_column(sa.ForeignKey("stores.id"), index=True)
    title: Mapped[str] = mapped_column(sa.String(150))
    description: Mapped[str | None] = mapped_column(sa.Text)
    starts_at: Mapped[datetime] = mapped_column(sa.DateTime(timezone=True), index=True)
    ends_at: Mapped[datetime | None] = mapped_column(sa.DateTime(timezone=True))
    # Affiche : chemin relatif à MEDIA_ROOT (servi sous /media), comme les photos des produits.
    image_path: Mapped[str | None] = mapped_column(sa.String(255))
    is_published: Mapped[bool] = mapped_column(default=False, server_default=sa.false())

    store: Mapped[Store] = relationship(lazy="selectin")

    @property
    def image_url(self) -> str | None:
        return f"/media/{self.image_path}" if self.image_path else None
