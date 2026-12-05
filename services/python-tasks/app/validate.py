"""Business rules for a new task. Mirrors services/go-tasks/tasks.go.

Tested by unit tests in tests/test_validate.py.
"""

MAX_TITLE_LENGTH = 200
PRIORITIES = ("low", "medium", "high")


class ValidationError(ValueError):
    pass


def validate_task(data: dict) -> dict:
    title = data.get("title")
    if not isinstance(title, str) or not title.strip():
        raise ValidationError("title is required")
    title = title.strip()
    if len(title) > MAX_TITLE_LENGTH:  # len() counts characters in Python 3
        raise ValidationError("title must be 200 characters or fewer")

    priority = data.get("priority") or "medium"
    if not isinstance(priority, str) or priority.lower() not in PRIORITIES:
        raise ValidationError("priority must be one of: low, medium, high")

    return {"title": title, "priority": priority.lower()}
