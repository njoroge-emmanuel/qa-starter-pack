"""HTTP routes (FastAPI). Backend tests in tests/test_api.py call this app in memory.

Run locally: uvicorn app.main:app --port 3002   (from services/python-tasks)
"""

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from .validate import ValidationError, validate_task

ALLOWED_FIELDS = {"title", "priority"}


def create_app() -> FastAPI:
    app = FastAPI(title="Tasks API (Python sample)")
    tasks: dict[int, dict] = {}
    counter = {"next": 1}

    @app.exception_handler(RequestValidationError)
    async def bad_request(_request: Request, _exc: RequestValidationError):
        return JSONResponse(status_code=400, content={"error": "request is not valid"})

    @app.get("/health")
    def health():
        return {"status": "ok"}

    @app.get("/tasks")
    def list_tasks():
        return list(tasks.values())

    @app.post("/tasks", status_code=201)
    async def create_task(request: Request):
        try:
            body = await request.json()
        except ValueError:
            return JSONResponse(status_code=400, content={"error": "request body must be valid JSON"})
        if not isinstance(body, dict) or set(body) - ALLOWED_FIELDS:
            return JSONResponse(
                status_code=400,
                content={"error": "request body must be valid JSON with only title and priority"},
            )
        try:
            valid = validate_task(body)
        except ValidationError as err:
            return JSONResponse(status_code=400, content={"error": str(err)})
        task = {"id": counter["next"], **valid, "done": False}
        tasks[task["id"]] = task
        counter["next"] += 1
        return task

    @app.get("/tasks/{task_id}")
    def get_task(task_id: str):
        if not task_id.isdigit() or int(task_id) < 1:
            return JSONResponse(status_code=400, content={"error": "id must be a positive whole number"})
        task = tasks.get(int(task_id))
        if task is None:
            return JSONResponse(status_code=404, content={"error": "task not found"})
        return task

    return app


app = create_app()
