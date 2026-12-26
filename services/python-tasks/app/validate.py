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

    # Half of a character pair can't be sent as text. If it were saved, it would break the whole list.
    try:
        title.encode("utf-8")
    except UnicodeEncodeError:
        raise ValidationError("title contains invalid characters") from None

    # Only null and "" mean "not given". `or` would also hide 0, False, [] and {}.
    priority = data.get("priority")
    if priority is None or priority == "":
        priority = "medium"
    if not isinstance(priority, str) or priority.lower() not in PRIORITIES:
        raise ValidationError("priority must be one of: low, medium, high")

    return {"title": title, "priority": priority.lower()}
