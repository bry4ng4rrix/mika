"""Bars : événements (ADMIN), page publique (sans compte) et réservations (isolées par bar)."""

from datetime import UTC, datetime, timedelta

import pytest

from app.core.config import settings
from app.main import app

PNG = b"\x89PNG\r\n\x1a\n" + b"\x00" * 64


def at(hours: float) -> str:
    return (datetime.now(UTC) + timedelta(hours=hours)).isoformat()


@pytest.fixture
def media_dir(tmp_path, monkeypatch):
    monkeypatch.setattr(settings, "MEDIA_ROOT", str(tmp_path))
    mount = next(route.app for route in app.routes if getattr(route, "path", None) == "/media")
    monkeypatch.setattr(mount, "all_directories", [tmp_path])
    return tmp_path


def create_event(client, headers, store, **fields):
    body = {"store_id": store.id, "title": "Soirée Jazz", "starts_at": at(48), **fields}
    response = client.post("/api/v1/events", headers=headers, json=body)
    assert response.status_code == 201, response.text
    return response.json()


def test_only_published_upcoming_events_of_open_bars_are_public(client, db, factory, admin_headers):
    bar, closed = factory.store("Le Comptoir"), factory.store("Bar fermé")
    published = create_event(client, admin_headers, bar, is_published=True, description="Quartet live")
    create_event(client, admin_headers, bar, title="Brouillon")
    create_event(client, admin_headers, bar, title="Passé", starts_at=at(-30), is_published=True)
    # Commencé il y a 2 h, sans heure de fin : toujours affiché ce soir.
    tonight = create_event(client, admin_headers, bar, title="Ce soir", starts_at=at(-2), is_published=True)
    hidden = create_event(client, admin_headers, closed, is_published=True)
    closed.is_active = False
    db.flush()

    body = client.get("/api/v1/public/events").json()

    assert [e["id"] for e in body["items"]] == [tonight["id"], published["id"]]
    assert body["items"][1]["title"] == "Soirée Jazz"  # casse conservée
    assert body["items"][1]["bar"]["name"] == "le comptoir"
    assert client.get(f"/api/v1/public/events/{hidden['id']}").status_code == 404


def test_public_info_lists_open_bars_without_central_store(client, factory):
    factory.store("Le Comptoir")
    factory.store("Bar fermé", is_active=False)
    body = client.get("/api/v1/public/info").json()
    assert [bar["name"] for bar in body["bars"]] == ["le comptoir"]
    assert body["name"]


def test_event_rules(client, factory, admin_headers):
    bar = factory.store("Le Comptoir")
    central = factory.central_store()
    base = {"store_id": bar.id, "title": "Concert", "starts_at": at(10)}

    ends_before = client.post("/api/v1/events", headers=admin_headers, json={**base, "ends_at": at(5)})
    in_central = client.post("/api/v1/events", headers=admin_headers, json={**base, "store_id": central.id})
    naive = client.post(
        "/api/v1/events", headers=admin_headers, json={**base, "starts_at": "2030-01-01T21:00"}
    )

    assert ends_before.status_code == 422
    assert in_central.json()["code"] == "NOT_A_BAR"
    assert naive.status_code == 422  # le fuseau horaire est obligatoire
    event = create_event(client, admin_headers, bar)
    patch = client.patch(f"/api/v1/events/{event['id']}", headers=admin_headers, json={"ends_at": at(1)})
    assert patch.status_code == 400


def test_vendeur_cannot_manage_events(client, factory):
    bar = factory.store()
    headers = factory.headers(factory.vendeur(bar))
    body = {"store_id": bar.id, "title": "Concert", "starts_at": at(10)}
    assert client.post("/api/v1/events", headers=headers, json=body).status_code == 403


def test_poster_upload_replaces_file_and_delete_removes_it(client, factory, admin_headers, media_dir):
    event = create_event(client, admin_headers, factory.store())
    url = f"/api/v1/events/{event['id']}/image"
    first = client.post(url, headers=admin_headers, files={"file": ("a.png", PNG, "image/png")}).json()
    second = client.post(url, headers=admin_headers, files={"file": ("b.png", PNG, "image/png")}).json()

    assert not (media_dir / first["image_url"].removeprefix("/media/")).exists()
    assert client.get(second["image_url"]).content == PNG
    assert client.delete(f"/api/v1/events/{event['id']}", headers=admin_headers).status_code == 204
    assert list((media_dir / "events").iterdir()) == []


def reserve(client, bar, **fields):
    body = {"bar_id": bar.id, "customer_name": "Hery Rabe", "phone": "034 12 345 67", "party_size": 4}
    return client.post("/api/v1/public/reservations", json={**body, "reserved_for": at(24), **fields})


def test_public_reservation_is_pending_and_validated(client, factory, admin_headers):
    bar, other = factory.store("Le Comptoir"), factory.store("Autre bar")
    event = create_event(client, admin_headers, bar, is_published=True)
    draft = create_event(client, admin_headers, bar, title="Brouillon")

    created = reserve(client, bar, event_id=event["id"])

    assert created.status_code == 201, created.text
    assert created.json()["status"] == "PENDING" and created.json()["bar"]["name"] == "le comptoir"
    assert reserve(client, bar, reserved_for=at(-1)).json()["code"] == "RESERVATION_IN_PAST"
    assert reserve(client, bar, reserved_for=at(24 * 400)).json()["code"] == "RESERVATION_TOO_FAR"
    assert reserve(client, factory.central_store()).status_code == 404
    assert reserve(client, other, event_id=event["id"]).status_code == 404  # événement d'un autre bar
    assert reserve(client, bar, event_id=draft["id"]).status_code == 404
    assert reserve(client, bar, party_size=0).status_code == 422
    assert reserve(client, bar, phone="pas un numéro").status_code == 422


def test_vendeur_sees_and_confirms_only_his_bar_reservations(client, factory, admin_headers):
    bar, other = factory.store("Le Comptoir"), factory.store("Autre bar")
    mine = reserve(client, bar).json()
    theirs = reserve(client, other).json()
    headers = factory.headers(factory.vendeur(bar))

    listed = client.get("/api/v1/reservations", headers=headers).json()
    confirmed = client.patch(
        f"/api/v1/reservations/{mine['id']}", headers=headers, json={"status": "CONFIRMED"}
    )
    forbidden = client.patch(
        f"/api/v1/reservations/{theirs['id']}", headers=headers, json={"status": "CANCELLED"}
    )

    assert [r["id"] for r in listed["items"]] == [mine["id"]]
    assert confirmed.json()["status"] == "CONFIRMED"
    assert forbidden.status_code == 403
    pending = client.get("/api/v1/reservations", headers=admin_headers, params={"status": "PENDING"}).json()
    assert [r["id"] for r in pending["items"]] == [theirs["id"]]
