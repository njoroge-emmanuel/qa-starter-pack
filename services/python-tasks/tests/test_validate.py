"""UNIT TESTS: one function, no server, no network.

Run: make test-unit   (or, from services/python-tasks: pytest -m unit)
"""

import pytest

from app.validate import ValidationError, validate_task

pytestmark = pytest.mark.unit


@pytest.mark.parametrize(
    "data, expected",
    [
        ({"title": "Write tests", "priority": "high"}, {"title": "Write tests", "priority": "high"}),
        ({"title": "Write tests"}, {"title": "Write tests", "priority": "medium"}),
        ({"title": "Write tests", "priority": ""}, {"title": "Write tests", "priority": "medium"}),
        ({"title": "Write tests", "priority": None}, {"title": "Write tests", "priority": "medium"}),
        ({"title": "Write tests", "priority": "HIGH"}, {"title": "Write tests", "priority": "high"}),
        ({"title": "  Write tests  ", "priority": "low"}, {"title": "Write tests", "priority": "low"}),
        ({"title": "a" * 200}, {"title": "a" * 200, "priority": "medium"}),
        ({"title": "é" * 200}, {"title": "é" * 200, "priority": "medium"}),
        ({"title": "Ship it 🚀"}, {"title": "Ship it 🚀", "priority": "medium"}),
    ],
    ids=["valid", "default priority", "empty priority", "null priority", "case-insensitive", "trimmed", "at limit", "multi-byte", "emoji"],
)
def test_accepts_valid_input(data, expected):
    assert validate_task(data) == expected


@pytest.mark.parametrize(
    "data, message",
    [
        ({"priority": "low"}, "title is required"),
        ({"title": ""}, "title is required"),
        ({"title": "   "}, "title is required"),
        ({"title": 42}, "title is required"),
        ({"title": "a" * 201}, "200 characters"),
        ({"title": "x", "priority": "urgent"}, "priority must be"),
        ({"title": "x", "priority": 3}, "priority must be"),
        ({"title": "x", "priority": 0}, "priority must be"),
        ({"title": "x", "priority": False}, "priority must be"),
        ({"title": "x", "priority": []}, "priority must be"),
        ({"title": "x", "priority": {}}, "priority must be"),
        ({"title": "\ud800"}, "invalid characters"),
    ],
    ids=["missing title", "empty title", "spaces only", "not text", "over limit", "unknown priority", "priority not text", "zero priority", "false priority", "empty list priority", "empty object priority", "broken character"],
)
def test_rejects_invalid_input(data, message):
    with pytest.raises(ValidationError, match=message):
        validate_task(data)
