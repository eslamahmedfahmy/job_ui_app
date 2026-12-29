"""Command line over the matcher. This is what an agent calls."""

import argparse
import json
import sys
from datetime import date, datetime
from pathlib import Path

from . import core, ledger

DATA_DIR = Path(__file__).resolve().parent.parent / "data"
EXAMPLES = {
    "candidates": DATA_DIR / "candidates",
    "job": DATA_DIR / "job-example.txt",
}


def _parse_date(value):
    try:
        return datetime.strptime(value, "%Y-%m-%d").date()
    except ValueError:
        raise core.InputError('--as-of must be "YYYY-MM-DD" (got %r)' % value)


def _parse_interview_time(value):
    text = value.strip().replace(" ", "T")
    for pattern in ("%Y-%m-%dT%H:%M", "%Y-%m-%dT%H:%M:%S"):
        try:
            return datetime.strptime(text, pattern).strftime(pattern)
        except ValueError:
            continue
    raise core.InputError(
        '--at must be "YYYY-MM-DDTHH:MM" in the candidate\'s local time (got %r)'
        % value
    )


def _candidate(candidates, candidate_id):
    for candidate in candidates:
        if candidate.id == candidate_id:
            return candidate
    raise core.InputError(
        "no candidate with id %r. Known ids: %s"
        % (candidate_id, ", ".join(item.id for item in candidates))
    )


def _score_for(candidate, job, as_of):
    report = core.match([candidate], job, as_of=as_of)
    return report["results"][0]


def _emit(payload, as_json, text):
    if as_json:
        json.dump(payload, sys.stdout, indent=2, ensure_ascii=False)
        sys.stdout.write("\n")
    else:
        sys.stdout.write(text)


def cmd_match(args):
    candidates = core.load_candidates(args.candidates)
    job = core.load_job(args.job)
    as_of = _parse_date(args.as_of) if args.as_of else date.today()
    report = core.match(
        candidates,
        job,
        as_of=as_of,
        top=args.top,
        min_score=args.min_score,
        require_all=args.require_all,
    )
    if args.out:
        with open(args.out, "w", encoding="utf-8") as handle:
            json.dump(report, handle, indent=2, ensure_ascii=False)
            handle.write("\n")
    _emit(report, args.json, core.render_text(report))


def cmd_validate(args):
    candidates = core.load_candidates(args.candidates)
    summary = {
        "directory": str(args.candidates),
        "count": len(candidates),
        "candidates": [
            {
                "id": item.id,
                "name": item.name,
                "skills": len(item.skills),
                "experience_entries": len(item.experience),
                "source": item.source,
            }
            for item in candidates
        ],
    }
    text = "\n".join(
        [
            "%s: %d candidate file(s), all readable"
            % (args.candidates, len(candidates)),
        ]
        + [
            "  %s  %s  (%d skills, %d jobs)"
            % (item["id"], item["name"], item["skills"], item["experience_entries"])
            for item in summary["candidates"]
        ]
    )
    _emit(summary, args.json, text + "\n")


def cmd_apply(args):
    candidates = core.load_candidates(args.candidates)
    job = core.load_job(args.job)
    candidate = _candidate(candidates, args.candidate)
    as_of = _parse_date(args.as_of) if args.as_of else date.today()
    scored = _score_for(candidate, job, as_of)
    record = ledger.record_application(
        args.ledger,
        candidate.id,
        candidate.name,
        job,
        scored["score"],
        status=args.status,
        notes=args.notes,
    )
    text = "Recorded %s: %s for %s, status %s, score %d, in %s\n" % (
        record["id"],
        record["candidate_name"],
        record["job_role"] or "(no role)",
        record["status"],
        record["score"],
        args.ledger,
    )
    _emit({"record": record, "ledger": args.ledger}, args.json, text)


def cmd_interview(args):
    candidates = core.load_candidates(args.candidates)
    job = core.load_job(args.job)
    candidate = _candidate(candidates, args.candidate)
    at = _parse_interview_time(args.at)
    record = ledger.record_interview(
        args.ledger,
        candidate.id,
        candidate.name,
        job,
        at,
        location=args.location,
        notes=args.notes,
    )
    text = "Recorded %s: interview with %s at %s, in %s\n" % (
        record["id"],
        record["candidate_name"],
        record["at"],
        args.ledger,
    )
    _emit({"record": record, "ledger": args.ledger}, args.json, text)


def cmd_ledger(args):
    data = ledger.load(args.ledger)
    applications = data["applications"]
    interviews = data["interviews"]
    if args.candidate:
        applications = [a for a in applications if a.get("candidate_id") == args.candidate]
        interviews = [i for i in interviews if i.get("candidate_id") == args.candidate]
    payload = {
        "ledger": args.ledger,
        "applications": applications,
        "interviews": interviews,
        "application_count": len(applications),
        "interview_count": len(interviews),
    }
    lines = [
        "%s: %d application(s), %d interview(s)"
        % (args.ledger, len(applications), len(interviews))
    ]
    for item in applications:
        lines.append(
            "  %s  %s  %s at %s  status %s  score %s"
            % (
                item.get("id", ""),
                item.get("candidate_name", ""),
                item.get("job_role", ""),
                item.get("job_company", ""),
                item.get("status", ""),
                item.get("score", ""),
            )
        )
    for item in interviews:
        lines.append(
            "  %s  %s  interview at %s  status %s"
            % (
                item.get("id", ""),
                item.get("candidate_name", ""),
                item.get("at", ""),
                item.get("status", ""),
            )
        )
    _emit(payload, args.json, "\n".join(lines) + "\n")


def cmd_demo(args):
    candidates = core.load_candidates(EXAMPLES["candidates"])
    job = core.load_job(EXAMPLES["job"])
    report = core.match(candidates, job, as_of=date.today())
    _emit(report, args.json, core.render_text(report))


def build_parser():
    parser = argparse.ArgumentParser(
        prog="skill.py",
        description="Deterministic, offline candidate-to-job matching.",
    )
    parser.add_argument(
        "--version", action="version", version="candidate-match " + core.VERSION
    )
    sub = parser.add_subparsers(dest="command")

    def add_common(target, job_required=True):
        target.add_argument("--candidates", required=True, help="folder of candidate .json files")
        if job_required:
            target.add_argument("--job", required=True, help="job description .txt file")
        target.add_argument("--json", action="store_true", help="print JSON instead of text")

    match = sub.add_parser("match", help="score every candidate against a job description")
    add_common(match)
    match.add_argument("--top", type=int, default=None, help="keep only the first N results")
    match.add_argument("--min-score", type=int, default=None, help="drop results below this score")
    match.add_argument(
        "--require-all",
        action="store_true",
        help="drop candidates missing any required skill",
    )
    match.add_argument("--as-of", default=None, help="date used for years of experience, YYYY-MM-DD")
    match.add_argument("--out", default=None, help="also write the JSON report to this file")
    match.set_defaults(func=cmd_match)

    validate = sub.add_parser("validate", help="check that every candidate file reads")
    add_common(validate, job_required=False)
    validate.set_defaults(func=cmd_validate)

    apply_parser = sub.add_parser("apply", help="record an application in the ledger")
    add_common(apply_parser)
    apply_parser.add_argument("--candidate", required=True, help="candidate id")
    apply_parser.add_argument("--ledger", default=ledger.DEFAULT_LEDGER, help="ledger file")
    apply_parser.add_argument(
        "--status",
        default="applied",
        help="one of: " + ", ".join(ledger.APPLICATION_STATUSES),
    )
    apply_parser.add_argument("--notes", default="", help="free text")
    apply_parser.add_argument("--as-of", default=None, help="date used for the score, YYYY-MM-DD")
    apply_parser.set_defaults(func=cmd_apply)

    interview = sub.add_parser("interview", help="record an interview in the ledger")
    add_common(interview)
    interview.add_argument("--candidate", required=True, help="candidate id")
    interview.add_argument("--at", required=True, help="YYYY-MM-DDTHH:MM, candidate local time")
    interview.add_argument("--location", default="", help="where it happens")
    interview.add_argument("--ledger", default=ledger.DEFAULT_LEDGER, help="ledger file")
    interview.add_argument("--notes", default="", help="free text")
    interview.set_defaults(func=cmd_interview)

    ledger_parser = sub.add_parser("ledger", help="print the recorded applications and interviews")
    ledger_parser.add_argument("--ledger", default=ledger.DEFAULT_LEDGER, help="ledger file")
    ledger_parser.add_argument("--candidate", default=None, help="only this candidate id")
    ledger_parser.add_argument("--json", action="store_true", help="print JSON instead of text")
    ledger_parser.set_defaults(func=cmd_ledger)

    demo = sub.add_parser("demo", help="run a match on the bundled example data")
    demo.add_argument("--json", action="store_true", help="print JSON instead of text")
    demo.set_defaults(func=cmd_demo)

    return parser


def main(argv=None):
    parser = build_parser()
    args = parser.parse_args(argv)
    if not getattr(args, "func", None):
        parser.print_help()
        return 2
    try:
        args.func(args)
    except core.InputError as error:
        sys.stderr.write("error: %s\n" % error)
        return 2
    return 0
