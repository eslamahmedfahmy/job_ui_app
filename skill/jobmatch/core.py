"""Deterministic candidate-to-job matching.

Standard library only. No network, no API key, no model calls: the same
candidate files plus the same job description plus the same as-of date always
produce the same report, byte for byte.
"""

import json
import math
import re
from datetime import date
from pathlib import Path

VERSION = "1.0.0"

WEIGHTS = {"skills": 0.60, "experience": 0.25, "location": 0.15}

VERDICTS = ((80, "strong"), (60, "possible"), (40, "weak"), (0, "poor"))

JOB_KEYS = {
    "role": "role",
    "title": "role",
    "company": "company",
    "employer": "company",
    "required_skills": "required_skills",
    "required": "required_skills",
    "must_have": "required_skills",
    "nice_to_have": "nice_to_have",
    "nice to have": "nice_to_have",
    "bonus": "nice_to_have",
    "optional_skills": "nice_to_have",
    "min_years": "min_years",
    "years": "min_years",
    "min_experience": "min_years",
    "location": "location",
    "remote": "remote",
}

# Skill names that mean the same thing. Keys and values are compared after
# normalisation, so write them the way _normalise would write them.
SYNONYMS = {
    "js": "javascript",
    "ts": "typescript",
    "node": "node.js",
    "nodejs": "node.js",
    "postgres": "postgresql",
    "psql": "postgresql",
    "py": "python",
    "golang": "go",
    "k8s": "kubernetes",
    "powerbi": "power bi",
    "power-bi": "power bi",
    "ml": "machine learning",
    "rest api": "rest",
    "restful": "rest",
}


class InputError(Exception):
    """A candidate file or a job description could not be read."""


def _normalise(text):
    text = str(text).lower().replace("&", " and ")
    text = re.sub(r"[^a-z0-9+#. ]+", " ", text)
    return re.sub(r"\s+", " ", text).strip()


def _canonical(text):
    normalised = _normalise(text)
    return SYNONYMS.get(normalised, normalised)


def _skill_matches(required, offered):
    """True when a required skill and a candidate skill name the same thing."""
    want = _canonical(required)
    have = _canonical(offered)
    if not want or not have:
        return False
    if want == have:
        return True
    for short, long in ((want, have), (have, want)):
        if re.search(r"(^|\s)" + re.escape(short) + r"($|\s)", long):
            return True
    return False


def _split_list(value):
    return [part.strip() for part in re.split(r"[,;|]", value) if part.strip()]


def _parse_month(value, field, where):
    """'YYYY-MM' or 'YYYY-MM-DD' to a month index; None means "still there"."""
    if value is None:
        return None
    if isinstance(value, str):
        text = value.strip().lower()
        if text in ("", "now", "present", "current", "till now", "to date"):
            return None
        match = re.match(r"^(\d{4})-(\d{2})(-\d{2})?$", text)
        if match:
            year, month = int(match.group(1)), int(match.group(2))
            if 1 <= month <= 12:
                return year * 12 + (month - 1)
    raise InputError(
        '%s: %s must be "YYYY-MM", "YYYY-MM-DD", null or "now" (got %r)'
        % (where, field, value)
    )


def _months_between(start_index, end_index):
    return end_index - start_index


def _merged_months(intervals):
    """Union of (start, end) month spans, so overlapping jobs are not counted twice."""
    total = 0
    current_start = None
    current_end = None
    for start, end in sorted(intervals):
        if current_start is None:
            current_start, current_end = start, end
            continue
        if start <= current_end:
            current_end = max(current_end, end)
        else:
            total += current_end - current_start
            current_start, current_end = start, end
    if current_start is not None:
        total += current_end - current_start
    return total


class Candidate(object):
    def __init__(self, data, source):
        self.source = source
        if not isinstance(data, dict):
            raise InputError("%s: the file must contain a JSON object" % source)
        self.id = self._text(data, "id", required=True)
        self.name = self._text(data, "name", required=True)
        self.role = self._text(data, "role")
        self.location = self._text(data, "location")
        self.about = self._text(data, "about")
        self.skills = self._skills(data.get("skills"))
        self.experience = self._experience(data.get("experience"))

    def _text(self, data, key, required=False):
        value = data.get(key)
        if value is None:
            if required:
                raise InputError('%s: "%s" is required' % (self.source, key))
            return ""
        if not isinstance(value, str):
            raise InputError('%s: "%s" must be a string' % (self.source, key))
        value = value.strip()
        if required and not value:
            raise InputError('%s: "%s" cannot be empty' % (self.source, key))
        return value

    def _skills(self, raw):
        if raw is None:
            return []
        if not isinstance(raw, list):
            raise InputError('%s: "skills" must be a list' % self.source)
        skills = []
        for position, item in enumerate(raw):
            where = "%s: skills[%d]" % (self.source, position)
            if isinstance(item, str):
                name, level = item, None
            elif isinstance(item, dict):
                name, level = item.get("name"), item.get("level")
            else:
                raise InputError('%s must be a string or an object' % where)
            if not isinstance(name, str) or not name.strip():
                raise InputError('%s: "name" is required' % where)
            if level is not None:
                if not isinstance(level, int) or not 0 <= level <= 10:
                    raise InputError('%s: "level" must be a whole number 0-10' % where)
            skills.append({"name": name.strip(), "level": level})
        return skills

    def _experience(self, raw):
        if raw is None:
            return []
        if not isinstance(raw, list):
            raise InputError('%s: "experience" must be a list' % self.source)
        jobs = []
        for position, item in enumerate(raw):
            where = "%s: experience[%d]" % (self.source, position)
            if not isinstance(item, dict):
                raise InputError("%s must be an object" % where)
            role = item.get("role")
            company = item.get("company")
            if not isinstance(role, str) or not role.strip():
                raise InputError('%s: "role" is required' % where)
            jobs.append(
                {
                    "role": role.strip(),
                    "company": company.strip() if isinstance(company, str) else "",
                    "start": _parse_month(item.get("start"), "start", where),
                    "end": _parse_month(item.get("end"), "end", where),
                }
            )
        return jobs


def load_candidates(directory):
    """Every *.json file in the directory, one candidate per file, sorted by name."""
    path = Path(directory)
    if not path.is_dir():
        raise InputError("%s is not a directory" % directory)
    files = sorted(p for p in path.glob("*.json") if p.is_file())
    if not files:
        raise InputError("%s has no .json candidate files" % directory)
    candidates = []
    seen = {}
    for file_path in files:
        try:
            with open(str(file_path), "r", encoding="utf-8") as handle:
                data = json.load(handle)
        except ValueError as error:
            raise InputError("%s: not valid JSON (%s)" % (file_path, error))
        candidate = Candidate(data, str(file_path))
        if candidate.id in seen:
            raise InputError(
                "%s: id %r is already used by %s"
                % (file_path, candidate.id, seen[candidate.id])
            )
        seen[candidate.id] = str(file_path)
        candidates.append(candidate)
    return sorted(candidates, key=lambda item: item.id)


class Job(object):
    def __init__(self, text, source):
        self.source = source
        self.role = ""
        self.company = ""
        self.required_skills = []
        self.nice_to_have = []
        self.min_years = None
        self.location = ""
        self.remote = False
        self.notes = []
        self._parse(text)

    def _parse(self, text):
        for number, raw_line in enumerate(str(text).splitlines(), start=1):
            line = raw_line.strip()
            if not line:
                continue
            match = re.match(r"^([A-Za-z_][A-Za-z_ ]*)\s*:\s*(.*)$", line)
            if not match:
                self.notes.append(line)
                continue
            key = match.group(1).strip().lower().replace("_", " ")
            key = re.sub(r"\s+", " ", key)
            value = match.group(2).strip()
            if key in ("notes", "note", "description"):
                self.notes.append(value)
                continue
            field = JOB_KEYS.get(key) or JOB_KEYS.get(key.replace(" ", "_"))
            if field is None:
                raise InputError(
                    "%s line %d: unknown key %r. Known keys: %s"
                    % (
                        self.source,
                        number,
                        match.group(1).strip(),
                        ", ".join(sorted(JOB_KEYS)),
                    )
                )
            if field == "role":
                self.role = value
            elif field == "company":
                self.company = value
            elif field == "required_skills":
                self.required_skills.extend(_split_list(value))
            elif field == "nice_to_have":
                self.nice_to_have.extend(_split_list(value))
            elif field == "min_years":
                try:
                    self.min_years = int(value)
                except ValueError:
                    raise InputError(
                        "%s line %d: min_years must be a whole number (got %r)"
                        % (self.source, number, value)
                    )
                if self.min_years < 0:
                    raise InputError("%s line %d: min_years cannot be negative" % (self.source, number))
            elif field == "location":
                self.location = value
            elif field == "remote":
                self.remote = value.strip().lower() in (
                    "yes",
                    "true",
                    "1",
                    "y",
                    "remote",
                )
        if not self.required_skills and not self.role:
            raise InputError(
                "%s: no role and no required_skills. Write at least "
                '"role: ..." and "required_skills: A, B" at the top of the file.'
                % self.source
            )

    def as_dict(self):
        return {
            "role": self.role,
            "company": self.company,
            "required_skills": list(self.required_skills),
            "nice_to_have": list(self.nice_to_have),
            "min_years": self.min_years,
            "location": self.location,
            "remote": self.remote,
            "notes": " ".join(self.notes),
        }


def load_job(path):
    try:
        with open(str(path), "r", encoding="utf-8") as handle:
            text = handle.read()
    except IOError as error:
        raise InputError("cannot read job description %s (%s)" % (path, error))
    return Job(text, str(path))


def _years(candidate, as_of_month):
    """Years of experience and how many entries could not be counted."""
    intervals = []
    skipped = 0
    for job in candidate.experience:
        start = job["start"]
        end = job["end"]
        if start is None:
            skipped += 1
            continue
        if end is None:
            end = as_of_month
        if end <= start:
            skipped += 1
            continue
        intervals.append((start, end))
    return _merged_months(intervals) / 12.0, skipped


def _place_parts(text):
    """A location split on commas, lowercased: "Berlin, Germany" -> [berlin, germany]."""
    return [part.strip().lower() for part in str(text).split(",") if part.strip()]


def _location_fit(job, candidate):
    """How well the candidate's location meets the job's, and the sentence for it."""
    if not job.location:
        return "exact", "the job does not name a location"
    have_parts = _place_parts(candidate.location)
    want_parts = _place_parts(job.location)
    if not have_parts:
        if job.remote:
            return "remote", "the candidate lists no location and the job allows remote"
        return "mismatch", "the candidate lists no location and the job does not allow remote"
    if _normalise(candidate.location) == _normalise(job.location):
        return "exact", "%s matches the job location exactly" % candidate.location
    city = want_parts[0]
    country = want_parts[-1]
    if city in have_parts:
        return "city", "%s is in %s" % (candidate.location, city)
    if country in have_parts:
        return "country", "%s is in the right country (%s), not the city" % (
            candidate.location,
            country,
        )
    if job.remote:
        return "remote", "%s is not %s, but the job allows remote" % (
            candidate.location,
            job.location,
        )
    return "mismatch", "%s is not %s and the job does not allow remote" % (
        candidate.location,
        job.location,
    )


LOCATION_SCORES = {
    "exact": 1.0,
    "city": 0.9,
    "country": 0.7,
    "remote": 0.6,
    "mismatch": 0.0,
}


def _score_candidate(candidate, job, as_of_month):
    matched = []
    missing = []
    for required in job.required_skills:
        found = None
        for skill in candidate.skills:
            if _skill_matches(required, skill["name"]):
                found = skill
                break
        if found is None:
            missing.append(required)
        else:
            matched.append(
                {
                    "required": required,
                    "candidate_skill": found["name"],
                    "level": found["level"],
                }
            )

    nice_matched = []
    for nice in job.nice_to_have:
        for skill in candidate.skills:
            if _skill_matches(nice, skill["name"]):
                nice_matched.append(nice)
                break

    years, skipped_jobs = _years(candidate, as_of_month)
    if job.min_years is None:
        experience_score = 1.0
    elif job.min_years == 0:
        experience_score = 1.0
    else:
        experience_score = min(1.0, years / float(job.min_years))

    if job.required_skills:
        skills_score = len(matched) / float(len(job.required_skills))
    else:
        skills_score = 1.0

    fit, fit_sentence = _location_fit(job, candidate)
    location_score = LOCATION_SCORES[fit]

    weighted = (
        WEIGHTS["skills"] * skills_score
        + WEIGHTS["experience"] * experience_score
        + WEIGHTS["location"] * location_score
    )
    # Round half up, so 0.355 is 36 and not 35 or 37 depending on float luck.
    score = int(math.floor(100 * weighted + 0.5))
    verdict = "poor"
    for threshold, label in VERDICTS:
        if score >= threshold:
            verdict = label
            break

    reasons = []
    if job.required_skills:
        if matched:
            reasons.append(
                "has %d of %d required skills: %s"
                % (
                    len(matched),
                    len(job.required_skills),
                    ", ".join(
                        item["candidate_skill"]
                        if _normalise(item["candidate_skill"]) != _normalise(item["required"])
                        else item["required"]
                        for item in matched
                    ),
                )
            )
        if missing:
            reasons.append("missing required skills: %s" % ", ".join(missing))
    else:
        reasons.append(
            "the job lists no required_skills, so the skills part of the score "
            "does not separate candidates"
        )
    if skipped_jobs:
        reasons.append(
            "%d experience entr%s could not be counted (no start date, or an end "
            "before the start)"
            % (skipped_jobs, "y" if skipped_jobs == 1 else "ies")
        )
    if job.min_years is None:
        reasons.append("%.1f years of experience; the job sets no minimum" % years)
    else:
        reasons.append(
            "%.1f years of experience against %d required (%s)"
            % (
                years,
                job.min_years,
                "met" if years >= job.min_years else "short",
            )
        )
    reasons.append(fit_sentence)
    if nice_matched:
        reasons.append("also has nice-to-have skills: %s" % ", ".join(nice_matched))
    elif job.nice_to_have:
        reasons.append("none of the nice-to-have skills: %s" % ", ".join(job.nice_to_have))
    if candidate.role:
        reasons.append("current listed role: %s" % candidate.role)

    return {
        "candidate_id": candidate.id,
        "name": candidate.name,
        "role": candidate.role,
        "location": candidate.location,
        "score": score,
        "verdict": verdict,
        "matched_skills": matched,
        "missing_skills": missing,
        "nice_to_have_matched": nice_matched,
        "years_experience": round(years, 1),
        "location_fit": fit,
        "components": {
            "skills_score": round(skills_score, 4),
            "experience_score": round(experience_score, 4),
            "location_score": round(location_score, 4),
        },
        "reasons": reasons,
    }


def match(candidates, job, as_of=None, top=None, min_score=None, require_all=False):
    """The match report. Pure function of its arguments."""
    if as_of is None:
        as_of = date.today()
    as_of_month = as_of.year * 12 + (as_of.month - 1)

    results = [_score_candidate(candidate, job, as_of_month) for candidate in candidates]
    results.sort(key=lambda item: (-item["score"], item["candidate_id"]))

    if require_all and job.required_skills:
        results = [item for item in results if not item["missing_skills"]]
    if min_score is not None:
        results = [item for item in results if item["score"] >= min_score]
    if top is not None:
        results = results[:top]

    return {
        "skill": "candidate-match",
        "version": VERSION,
        "as_of": as_of.isoformat(),
        "job": job.as_dict(),
        "weights": dict(WEIGHTS),
        "candidate_count": len(candidates),
        "matched_count": len(results),
        "results": results,
    }


def render_text(report):
    """The same report as plain text, for a person reading the terminal."""
    lines = []
    job = report["job"]
    header = job["role"] or "(no role given)"
    if job["company"]:
        header += " at " + job["company"]
    lines.append("Job: %s" % header)
    bits = []
    if job["required_skills"]:
        bits.append("required: " + ", ".join(job["required_skills"]))
    if job["min_years"] is not None:
        bits.append("min %d years" % job["min_years"])
    if job["location"]:
        bits.append(job["location"])
    bits.append("remote: %s" % ("yes" if job["remote"] else "no"))
    lines.append(" | ".join(bits))
    lines.append(
        "as of %s | %d candidate(s) read, %d in the report"
        % (report["as_of"], report["candidate_count"], report["matched_count"])
    )
    lines.append("")
    if not report["results"]:
        lines.append("No candidate passed the filters.")
        return "\n".join(lines)
    for position, item in enumerate(report["results"], start=1):
        lines.append(
            "%d. %s (%s)  score %d  %s"
            % (position, item["name"], item["candidate_id"], item["score"], item["verdict"])
        )
        for reason in item["reasons"]:
            lines.append("   - " + reason)
        lines.append("")
    return "\n".join(lines).rstrip() + "\n"
