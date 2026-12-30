"""candidate-match: deterministic, offline candidate-to-job matching."""

from .core import (  # noqa: F401
    VERSION,
    InputError,
    Job,
    Candidate,
    load_candidates,
    load_job,
    match,
    render_text,
)

__all__ = [
    "VERSION",
    "InputError",
    "Job",
    "Candidate",
    "load_candidates",
    "load_job",
    "match",
    "render_text",
]
