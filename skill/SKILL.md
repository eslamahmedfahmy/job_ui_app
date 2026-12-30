---
name: candidate-match
description: Rank candidate profiles against one job description, offline and deterministically. Use it when someone gives you a folder of candidate data and a job description and wants a scored shortlist with written reasons, or wants applications and interviews recorded in a local file. Pure Python 3 standard library - no network, no API key, no model calls, no cost.
---

# candidate-match

Reads one candidate profile per JSON file from a folder, reads a job description
from a text file, and prints a ranked match report: which required skills each
candidate has and which are missing, their years of experience, how their
location fits the job, a 0-100 score, and the reasons for that score in plain
sentences. It can also record an application or an interview in a local JSON
ledger.

The same inputs and the same `--as-of` date always produce the same report.
There is no model call, no ranking you cannot explain, and nothing leaves the
machine.

## When to use it

- "Here are five candidates and this job ad, who fits best?"
- "Which of these candidates are missing the skills we asked for?"
- "Keep track of who we applied to and when the interviews are."

## When not to use it

- The candidates are PDFs or Word CVs. This reads JSON only; convert first, or
  use a tool that extracts text.
- The job description is free prose with no `key: value` lines. This needs the
  small header format below; it does not guess requirements out of prose.
- You need judgement about people: culture fit, career changes, gaps, salary.
  It scores what the files say and nothing else.

## Requirements

- Python 3.8 or newer, standard library only. Nothing to install.
- No network access is used or needed.
- Flutter and Dart are **not** required to use the skill. The Flutter app in the
  same repository is a separate demo of the same idea.

Check it runs:

```
python3 --version
python3 skill.py --version
```

## Quick start

From the folder that contains `SKILL.md`:

```
# 1. See it work on the bundled example data
python3 skill.py demo

# 2. Score your own folder of candidates against your own job description
python3 skill.py match --candidates ./candidates --job ./job.txt --json

# 3. Check that every candidate file is readable before you trust a report
python3 skill.py validate --candidates ./candidates
```

`demo` needs no arguments and no files. Its output starts like this:

```
Job: Senior Flutter Developer at Acme Mobile
required: Flutter, Dart, Firebase, CI/CD | min 3 years | Berlin, Germany | remote: no
as of 2026-12-29 | 5 candidate(s) read, 5 in the report

1. Marco Bianchi (marco)  score 70  possible
   - has 3 of 4 required skills: Flutter, Dart, Firebase
   - missing required skills: CI/CD
   - 8.2 years of experience against 3 required (met)
   - milan, italy is not Berlin, Germany and the job does not allow remote
```

The dates and years above move with the day you run it: experience is measured
to today unless you pass `--as-of YYYY-MM-DD`.

## Commands

All commands print text by default. Add `--json` to print the same result as
JSON on stdout instead, which is what an agent should parse.

| Command | What it does |
| --- | --- |
| `match --candidates DIR --job FILE [--json] [--top N] [--min-score N] [--require-all] [--as-of YYYY-MM-DD] [--out FILE]` | Score every candidate and print a ranked report |
| `validate --candidates DIR [--json]` | Read every candidate file and list what it found |
| `apply --candidates DIR --job FILE --candidate ID [--ledger FILE] [--status S] [--notes TEXT] [--json]` | Record an application, with the candidate's current score |
| `interview --candidates DIR --job FILE --candidate ID --at YYYY-MM-DDTHH:MM [--location TEXT] [--ledger FILE] [--json]` | Record an interview |
| `ledger [--ledger FILE] [--candidate ID] [--json]` | Print what has been recorded |
| `demo [--json]` | Run a match on the bundled example data |

Filters on `match`:

- `--top N` keeps the first N results after sorting.
- `--min-score N` drops results scoring below N.
- `--require-all` drops any candidate missing even one required skill.
- `--as-of YYYY-MM-DD` is the date "years of experience" is measured at.
  Default is today; pass a date when you want a report you can reproduce later.
- `--out FILE` also writes the JSON report to a file.

## Candidate file format

One candidate per `.json` file, in a folder. Any file name; the `id` inside is
what other commands use. Every person in `data/candidates/` is invented - the
names, companies, dates and skills were written for the example and belong to
nobody. Example:

```json
{
  "id": "marco",
  "name": "Marco Bianchi",
  "role": "flutter developer",
  "location": "milan, italy",
  "about": "mobile developer shipping flutter apps for four years.",
  "skills": [
    {"name": "Flutter", "level": 9},
    {"name": "Dart", "level": 9},
    {"name": "Firebase", "level": 7}
  ],
  "experience": [
    {"role": "flutter developer", "company": "appforge", "start": "2022-03", "end": null},
    {"role": "android developer", "company": "mobilio", "start": "2018-09", "end": "2022-02"}
  ]
}
```

| Field | Required | Notes |
| --- | --- | --- |
| `id` | yes | Unique in the folder; used by `apply` and `interview` |
| `name` | yes | Shown in the report |
| `role` | no | Current or headline role, shown as context |
| `location` | no | Free text, best written `city, country` |
| `about` | no | Free text, not scored |
| `skills` | no | List of objects `{"name": ..., "level": 0-10}` or plain strings |
| `experience` | no | List of `{"role", "company", "start", "end"}` |

Dates are `"YYYY-MM"` or `"YYYY-MM-DD"`, or `null`/`"now"` for "still there".
Any other date format is refused with the file name and the field, rather than
counted as zero.

Skill levels are optional and only shown; they do not change the score.

## Job description format

A text file of `key: value` lines. Everything else is kept as notes.

```
role: Senior Flutter Developer
company: Acme Mobile
required_skills: Flutter, Dart, Firebase, CI/CD
nice_to_have: Kotlin, GraphQL
min_years: 3
location: Berlin, Germany
remote: no
notes: On-site product team, Android and iOS from one Flutter codebase.
```

| Key | Meaning |
| --- | --- |
| `role` (or `title`) | Job title, shown in the report |
| `company` (or `employer`) | Shown in the report |
| `required_skills` (or `required`, `must_have`) | Comma, semicolon or pipe separated |
| `nice_to_have` (or `bonus`, `optional_skills`) | Comma separated; mentioned in reasons, not scored |
| `min_years` (or `years`, `min_experience`) | Whole number |
| `location` | Free text, best written `city, country` |
| `remote` | `yes`/`true`/`1` or `no`/`false` |
| `notes` (or `note`, `description`) | Free text |

An unknown key is refused with the line number and the list of known keys, so a
typo cannot silently drop a requirement.

## What the report contains

`match --json` prints:

```json
{
  "skill": "candidate-match",
  "version": "1.0.0",
  "as_of": "2026-12-29",
  "job": {
    "role": "Senior Flutter Developer",
    "company": "Acme Mobile",
    "required_skills": ["Flutter", "Dart", "Firebase", "CI/CD"],
    "nice_to_have": ["Kotlin", "GraphQL"],
    "min_years": 3,
    "location": "Berlin, Germany",
    "remote": false,
    "notes": "On-site product team, Android and iOS from one Flutter codebase."
  },
  "weights": {"skills": 0.6, "experience": 0.25, "location": 0.15},
  "candidate_count": 5,
  "matched_count": 5,
  "results": [
    {
      "candidate_id": "marco",
      "name": "Marco Bianchi",
      "role": "flutter developer",
      "location": "milan, italy",
      "score": 70,
      "verdict": "possible",
      "matched_skills": [
        {"required": "Flutter", "candidate_skill": "Flutter", "level": 9},
        {"required": "Dart", "candidate_skill": "Dart", "level": 9},
        {"required": "Firebase", "candidate_skill": "Firebase", "level": 7}
      ],
      "missing_skills": ["CI/CD"],
      "nice_to_have_matched": [],
      "years_experience": 8.2,
      "location_fit": "mismatch",
      "components": {
        "skills_score": 0.75,
        "experience_score": 1.0,
        "location_score": 0.0
      },
      "reasons": [
        "has 3 of 4 required skills: Flutter, Dart, Firebase",
        "missing required skills: CI/CD",
        "8.2 years of experience against 3 required (met)",
        "milan, italy is not Berlin, Germany and the job does not allow remote",
        "none of the nice-to-have skills: Kotlin, GraphQL",
        "current listed role: flutter developer"
      ]
    }
  ]
}
```

Results are sorted by score, highest first; equal scores by candidate id, so the
order never changes between runs.

## How the score is computed

`score = 100 * (0.60 * skills + 0.25 * experience + 0.15 * location)`, rounded
half up to a whole number.

- **skills**: matched required skills / required skills listed. If the job lists
  no required skills, this part is 1.0 for everyone and a reason says so.
- **experience**: `min(1, years / min_years)`. If the job sets no `min_years`,
  this part is 1.0 for everyone.
- **location**: `exact` 1.0, same city 0.9, same country 0.7, `remote` 0.6 (the
  job allows remote and the candidate is elsewhere), `mismatch` 0.0.

Verdicts: 80+ `strong`, 60-79 `possible`, 40-59 `weak`, below 40 `poor`.

Two things to know about how it counts:

- **Years of experience** is the union of the experience date ranges up to
  `--as-of`, so two overlapping jobs are not counted twice. A job with no start
  date is skipped and the report says how many were skipped.
- **Skill matching** is on names, not meaning: exact after lowercasing and
  stripping punctuation, a small built-in synonym list (`node` = `node.js`,
  `postgres` = `postgresql`, `js` = `javascript`, `k8s` = `kubernetes`,
  `powerbi` = `power bi`, and a few more), or one name appearing as a whole word
  inside the other (`Figma` matches `Figma design systems`). `SQL` does not
  match `NoSQL`.

## The ledger

`apply` and `interview` write to one JSON file, `jobmatch-ledger.json` in the
current directory unless you pass `--ledger`. It is created on first write and
rewritten in full through a temporary file, so a failed write cannot leave half
a record behind.

```json
{
  "version": 1,
  "applications": [
    {
      "id": "app-0001",
      "candidate_id": "marco",
      "candidate_name": "Marco Bianchi",
      "job_role": "Senior Flutter Developer",
      "job_company": "Acme Mobile",
      "score": 70,
      "status": "applied",
      "recorded_at": "2026-12-29T21:40:11",
      "notes": ""
    }
  ],
  "interviews": []
}
```

Application statuses: `applied`, `screening`, `interview`, `offer`, `rejected`,
`hired`. Interviews are stored in time order with status `scheduled`. Ids are
sequential (`app-0001`, `int-0001`). `recorded_at` is when the record was
written; it is the only field that depends on the clock.

## Errors and exit codes

- `0`: the command ran.
- `2`: bad input or bad usage, with one line on stderr starting `error:` that
  names the file and the field. Nothing is written.

Typical messages: a missing `id`, a date that is not `YYYY-MM`, a skill level
outside 0-10, two files with the same id, an unknown job key, a candidate id that
does not exist (the message lists the known ids).

## Privacy and security

What it reads: only the candidate folder and the job description file you pass
on the command line. It does not look anywhere else on the machine.

What it writes: the report to the screen, or to the file you name with `--out`,
and the ledger to the file you name with `--ledger` (`jobmatch-ledger.json` in
the current folder by default). The ledger is rewritten through a temporary file
in the same folder and then renamed. Delete that file and everything the skill
stored is gone.

No network. The package imports only the Python standard library (`json`, `re`,
`math`, `os`, `sys`, `argparse`, `pathlib`, `datetime`, `tempfile`). There is no
HTTP client, no socket, no telemetry, no update check and no analytics. It makes
no calls out and needs no account, key or login.

It collects nothing and sends nothing anywhere. It also runs no shell commands
and executes nothing from the files it reads: candidate and job files are parsed
as data, never as code.

The data stays where it is. Reading other people's candidate data is still a
privacy duty on you: keep the folder and the ledger to yourself, and do not
paste their contents into an online service unless you are allowed to.

The example data in this package is invented (see `data/README.md`). There are
no secrets, tokens or keys anywhere in the package, and a check in the
repository fails the build if a secret-shaped string is ever committed to it.

## Limits

- JSON candidate files only. No PDF, DOCX or LinkedIn import.
- Names, not meaning: "Kubernetes" and "container orchestration" are different
  skills to this tool unless you add the words to the candidate file.
- English-ish, Latin-script skill names. The synonym list is short and fixed.
- Location fit is string matching on comma-separated parts. It does not know
  that "Munich" is in "Bavaria", or that "UK" is "United Kingdom".
- No salary, seniority, language or visa logic.
- One local ledger file, no multi-user locking. Do not run two writers at once.
- It does not decide anything. It scores the files it is given and writes down
  why; a person makes the call.

## What is in the package

```
SKILL.md                     this file
skill.py                     entry point: python3 skill.py <command>
jobmatch/core.py             loading, parsing, scoring
jobmatch/ledger.py           the applications and interviews file
jobmatch/cli.py              the commands
LICENSE                      MIT, Copyright (c) 2026 Eslam Ahmed Fahmy
data/README.md               says the example data is invented
data/candidates/*.json       five example candidates (invented people)
data/job-example.txt         example job description, on-site
data/job-example-remote.txt  example job description, remote allowed
tests/test_skill.py          38 tests, standard library unittest
```

Run the tests from this folder:

```
python3 -m unittest discover -s tests -t .
```

## Licence

MIT. Copyright (c) 2026 Eslam Ahmed Fahmy. The full text is in `LICENSE` in this
folder.

If you redistribute this skill or a modified copy of it, keep the copyright
notice: the MIT terms require the copyright notice and this permission notice
to stay with all copies or substantial portions of the software.
