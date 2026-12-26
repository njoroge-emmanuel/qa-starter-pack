"""BACKEND TESTS: the real FastAPI app, called in memory with TestClient (no port opened).

Run: make test-backend   (or, from services/python-tasks: pytest -m backend)
"""

import pytest
from fastapi.testclient import TestClient

from app.main import create_app

pytestmark = pytest.mark.backend


@pytest.fixture
def client():
    return TestClient(create_app())  # fresh, empty store for every test


def test_health(client):
    res = client.get("/health")
    assert res.status_code == 200
    assert res.json() == {"status": "ok"}


def test_create_then_fetch(client):
    created = client.post("/tasks", json={"title": "Ship it", "priority": "high"})
    assert created.status_code == 201
    assert created.json() == {"id": 1, "title": "Ship it", "priority": "high", "done": False}

    fetched = client.get("/tasks/1")
    assert fetched.status_code == 200
    assert fetched.json() == created.json()


@pytest.mark.parametrize(
    "body",
    ['{"title":', '{"title": "x", "admin": true}', '{"priority": "low"}', '{"title": "x", "priority": "urgent"}', "[]"],
    ids=["broken JSON", "unknown field", "missing title", "bad priority", "not an object"],
)
def test_rejects_bad_input(client, body):
    res = client.post("/tasks", content=body, headers={"Content-Type": "application/json"})
    assert res.status_code == 400
    assert res.json()["error"]


@pytest.mark.parametrize(
    "path, status",
    [("/tasks/abc", 400), ("/tasks/0", 400), ("/tasks/999", 404)],
    ids=["non-numeric id", "zero id", "missing task"],
)
def test_get_errors(client, path, status):
    assert client.get(path).status_code == status


def test_broken_character_is_rejected_and_list_still_works(client):
    res = client.post("/tasks", content=b'{"title": "\\ud800"}')
    assert res.status_code == 400
    assert client.get("/tasks").json() == []