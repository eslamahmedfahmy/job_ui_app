"""The local applications and interviews file.

One JSON file on disk. No database, no network. Every write rewrites the whole
file, so a failed write cannot leave half a record behind.
"""

import json
import os
import tempfile
from datetime import datetime
from pathlib import Path

from .core import InputError

DEFAULT_LEDGER = "jobmatch-ledger.json"

APPLICATION_STATUSES = (
    "applied",
    "screening",
    "interview",
    "offer",
    "rejected",
    "hired",
)

INTERVIEW_STATUSES = ("scheduled", "done", "cancelled")


def _empty():
    return {"version": 1, "applications": [], "interviews": []}


def load(path):
    file_path = Path(path)
    if not file_path.exists():
        return _empty()
    try:
        with open(str(file_path), "r", encoding="utf-8") as handle:
            data = json.load(handle)
    except ValueError as error:
        raise InputError("%s: not valid JSON (%s)" % (path, error))
    if not isinstance(data, dict):
        raise InputError("%s: the ledger must contain a JSON object" % path)
    data.setdefault("version", 1)
    data.setdefault("applications", [])
    data.setdefault("interviews", [])
    if not isinstance(data["applications"], list) or not isinstance(
        data["interviews"], list
    ):
        raise InputError('%s: "applications" and "interviews" must be lists' % path)
    return data


def save(path, data):
    """Write through a temporary file in the same directory, then rename."""
    file_path = Path(path)
    directory = file_path.parent if str(file_path.parent) else Path(".")
    handle = tempfile.NamedTemporaryFile(
        "w", encoding="utf-8", dir=str(directory), delete=False, suffix=".tmp"
    )
    try:
        json.dump(data, handle, indent=2, ensure_ascii=False)
        handle.write("\n")
        handle.flush()
        os.fsync(handle.fileno())
    finally:
        handle.close()
    os.replace(handle.name, str(file_path))


def _next_id(existing, prefix):
    highest = 0
    for item in existing:
        identifier = item.get("id", "")
        if identifier.startswith(prefix + "-"):
            try:
                highest = max(highest, int(identifier.split("-", 1)[1]))
            except ValueError:
                continue
    return "%s-%04d" % (prefix, highest + 1)


def _now():
    return datetime.now().replace(microsecond=0).isoformat()


def record_application(
    path,
    candidate_id,
    candidate_name,
    job,
    score,
    status="applied",
    notes="",
    now=None,
):
    if status not in APPLICATION_STATUSES:
        raise InputError(
            "status %r is not one of: %s" % (status, ", ".join(APPLICATION_STATUSES))
        )
    data = load(path)
    record = {
        "id": _next_id(data["applications"], "app"),
        "candidate_id": candidate_id,
        "candidate_name": candidate_name,
        "job_role": job.role,
        "job_company": job.company,
        "score": score,
        "status": status,
        "recorded_at": now or _now(),
        "notes": notes,
    }
    data["applications"].append(record)
    save(path, data)
    return record


def record_interview(path, candidate_id, candidate_name, job, at, location="", notes="", now=None):
    data = load(path)
    record = {
        "id": _next_id(data["interviews"], "int"),
        "candidate_id": candidate_id,
        "candidate_name": candidate_name,
        "job_role": job.role,
        "job_company": job.company,
        "at": at,
        "location": location,
        "status": "scheduled",
        "recorded_at": now or _now(),
        "notes": notes,
    }
    data["interviews"].append(record)
    data["interviews"].sort(key=lambda item: (item.get("at", ""), item.get("id", "")))
    save(path, data)
    return record
