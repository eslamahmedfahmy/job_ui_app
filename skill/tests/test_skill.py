"""Tests for the candidate-match skill. Standard library only.

Run from the skill folder (the folder that holds SKILL.md):

    python3 -m unittest discover -s tests -t . -v
"""

import io
import json
import os
import shutil
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from jobmatch import cli, core, ledger  # noqa: E402

DATA = ROOT / "data"
AS_OF = date(2026, 12, 29)


def write(path, payload):
    with open(str(path), "w", encoding="utf-8") as handle:
        if isinstance(payload, str):
            handle.write(payload)
        else:
            json.dump(payload, handle, indent=2)
    return path


class TempDirTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="candidate-match-")

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def path(self, name):
        return os.path.join(self.tmp, name)


class LoadCandidatesTest(TempDirTest):
    def test_reads_the_bundled_candidates(self):
        candidates = core.load_candidates(DATA / "candidates")
        self.assertEqual([c.id for c in candidates], ["daniel", "hanna", "jonas", "lina", "marco"])
        marco = [c for c in candidates if c.id == "marco"][0]
        self.assertEqual(marco.skills[0]["name"], "Flutter")
        self.assertEqual(len(marco.experience), 2)

    def test_missing_id_is_reported_with_the_file(self):
        write(self.path("bad.json"), {"name": "No Id"})
        with self.assertRaises(core.InputError) as caught:
            core.load_candidates(self.tmp)
        self.assertIn("bad.json", str(caught.exception))
        self.assertIn("id", str(caught.exception))

    def test_bad_date_is_reported(self):
        write(self.path("c.json"), {"id": "c", "name": "C", "experience": [{"role": "dev", "start": "March 2020"}]})
        with self.assertRaises(core.InputError) as caught:
            core.load_candidates(self.tmp)
        self.assertIn("YYYY-MM", str(caught.exception))

    def test_duplicate_id_is_reported(self):
        write(self.path("a.json"), {"id": "same", "name": "A"})
        write(self.path("b.json"), {"id": "same", "name": "B"})
        with self.assertRaises(core.InputError) as caught:
            core.load_candidates(self.tmp)
        self.assertIn("already used", str(caught.exception))

    def test_broken_json_is_reported(self):
        write(self.path("a.json"), "{not json")
        with self.assertRaises(core.InputError):
            core.load_candidates(self.tmp)

    def test_empty_folder_is_reported(self):
        with self.assertRaises(core.InputError):
            core.load_candidates(self.tmp)

    def test_level_out_of_range_is_reported(self):
        write(self.path("c.json"), {"id": "c", "name": "C", "skills": [{"name": "Go", "level": 11}]})
        with self.assertRaises(core.InputError):
            core.load_candidates(self.tmp)


class JobTest(TempDirTest):
    def test_parses_every_field(self):
        job = core.load_job(DATA / "job-example.txt")
        self.assertEqual(job.role, "Senior Flutter Developer")
        self.assertEqual(job.company, "Acme Mobile")
        self.assertEqual(job.required_skills, ["Flutter", "Dart", "Firebase", "CI/CD"])
        self.assertEqual(job.nice_to_have, ["Kotlin", "GraphQL"])
        self.assertEqual(job.min_years, 3)
        self.assertEqual(job.location, "Berlin, Germany")
        self.assertFalse(job.remote)

    def test_remote_yes(self):
        job = core.load_job(DATA / "job-example-remote.txt")
        self.assertTrue(job.remote)

    def test_unknown_key_is_refused_with_the_line(self):
        path = write(self.path("job.txt"), "role: Dev\nsalery: 10\n")
        with self.assertRaises(core.InputError) as caught:
            core.load_job(path)
        self.assertIn("line 2", str(caught.exception))
        self.assertIn("salery", str(caught.exception))

    def test_empty_job_is_refused(self):
        path = write(self.path("job.txt"), "\n\n")
        with self.assertRaises(core.InputError):
            core.load_job(path)

    def test_missing_file_is_refused(self):
        with self.assertRaises(core.InputError):
            core.load_job(self.path("nope.txt"))


class SkillMatchingTest(unittest.TestCase):
    def test_synonyms_match(self):
        self.assertTrue(core._skill_matches("node", "Node.js"))
        self.assertTrue(core._skill_matches("Postgres", "PostgreSQL"))
        self.assertTrue(core._skill_matches("js", "JavaScript"))
        self.assertTrue(core._skill_matches("k8s", "Kubernetes"))

    def test_word_inside_a_longer_skill_name_matches(self):
        self.assertTrue(core._skill_matches("Figma", "Figma design systems"))
        self.assertTrue(core._skill_matches("design", "product design"))

    def test_unrelated_skills_do_not_match(self):
        self.assertFalse(core._skill_matches("Flutter", "Dart"))
        self.assertFalse(core._skill_matches("SQL", "NoSQL databases"))
        self.assertFalse(core._skill_matches("", "Dart"))


class ScoringTest(unittest.TestCase):
    def setUp(self):
        self.candidates = core.load_candidates(DATA / "candidates")

    def report(self, job_name="job-example.txt", **kwargs):
        job = core.load_job(DATA / job_name)
        return core.match(self.candidates, job, as_of=AS_OF, **kwargs)

    def result(self, report, candidate_id):
        return [item for item in report["results"] if item["candidate_id"] == candidate_id][0]

    def test_ranking_and_score(self):
        report = self.report()
        self.assertEqual(report["results"][0]["candidate_id"], "marco")
        marco = self.result(report, "marco")
        # 3 of 4 required skills, 8.2 years against 3, no location match:
        # 0.60 * 0.75 + 0.25 * 1.0 + 0.15 * 0.0 = 0.70
        self.assertEqual(marco["score"], 70)
        self.assertEqual(marco["verdict"], "possible")
        self.assertEqual(marco["missing_skills"], ["CI/CD"])
        self.assertEqual([m["required"] for m in marco["matched_skills"]], ["Flutter", "Dart", "Firebase"])

    def test_country_match_scores_above_no_match(self):
        report = self.report()
        lina = self.result(report, "lina")
        self.assertEqual(lina["location_fit"], "country")
        self.assertEqual(lina["score"], 36)  # 0.60 * 0 + 0.25 * 1 + 0.15 * 0.7 = 0.355

    def test_exact_location_match(self):
        hanna = self.result(self.report(), "hanna")
        self.assertEqual(hanna["location_fit"], "exact")

    def test_remote_job_accepts_another_country(self):
        report = self.report("job-example-remote.txt")
        jonas = self.result(report, "jonas")
        self.assertEqual(jonas["location_fit"], "remote")
        self.assertEqual(jonas["missing_skills"], [])
        self.assertEqual(jonas["verdict"], "strong")

    def test_overlapping_jobs_are_not_double_counted(self):
        # Hanna's four jobs overlap; the union is 03/2017 to 12/2026 = 9.7 years,
        # while adding them up would give more than 15.
        hanna = self.result(self.report(), "hanna")
        self.assertEqual(hanna["years_experience"], 9.7)

    def test_a_job_without_a_start_date_is_skipped_and_said_so(self):
        with tempfile.TemporaryDirectory() as folder:
            write(
                os.path.join(folder, "c.json"),
                {
                    "id": "c",
                    "name": "C",
                    "skills": [{"name": "Flutter", "level": 5}],
                    "experience": [{"role": "dev", "start": None, "end": None}],
                },
            )
            candidates = core.load_candidates(folder)
            job = core.load_job(DATA / "job-example.txt")
            report = core.match(candidates, job, as_of=AS_OF)
        item = report["results"][0]
        self.assertEqual(item["years_experience"], 0.0)
        self.assertTrue(any("could not be counted" in reason for reason in item["reasons"]))

    def test_require_all_drops_missing_skills(self):
        report = self.report(require_all=True)
        self.assertEqual([item["candidate_id"] for item in report["results"]], [])

    def test_min_score_and_top(self):
        report = self.report(min_score=30, top=2)
        self.assertEqual(report["matched_count"], 2)
        self.assertTrue(all(item["score"] >= 30 for item in report["results"]))

    def test_report_is_deterministic(self):
        first = json.dumps(self.report(), sort_keys=True)
        second = json.dumps(self.report(), sort_keys=True)
        self.assertEqual(first, second)

    def test_as_of_changes_years_not_structure(self):
        job = core.load_job(DATA / "job-example.txt")
        early = core.match(self.candidates, job, as_of=date(2022, 12, 29))
        marco = [item for item in early["results"] if item["candidate_id"] == "marco"][0]
        self.assertEqual(marco["years_experience"], 4.2)

    def test_every_result_carries_written_reasons(self):
        for item in self.report()["results"]:
            self.assertTrue(item["reasons"])
            self.assertTrue(all(isinstance(reason, str) for reason in item["reasons"]))


class LedgerTest(TempDirTest):
    def setUp(self):
        super().setUp()
        self.job = core.load_job(DATA / "job-example.txt")
        self.ledger_path = self.path("ledger.json")

    def test_records_an_application_with_the_score(self):
        record = ledger.record_application(
            self.ledger_path, "marco", "Marco Bianchi", self.job, 70, notes="sent cv"
        )
        self.assertEqual(record["id"], "app-0001")
        self.assertEqual(record["status"], "applied")
        self.assertEqual(record["score"], 70)
        saved = json.loads(Path(self.ledger_path).read_text(encoding="utf-8"))
        self.assertEqual(saved["applications"][0]["candidate_id"], "marco")

    def test_ids_keep_counting_and_survive_a_reload(self):
        ledger.record_application(self.ledger_path, "marco", "Marco", self.job, 70)
        second = ledger.record_application(self.ledger_path, "hanna", "Hanna", self.job, 40)
        self.assertEqual(second["id"], "app-0002")

    def test_unknown_status_is_refused(self):
        with self.assertRaises(core.InputError):
            ledger.record_application(self.ledger_path, "marco", "Marco", self.job, 70, status="maybe")

    def test_interviews_are_kept_in_time_order(self):
        ledger.record_interview(self.ledger_path, "hanna", "Hanna", self.job, "2027-01-10T10:00")
        ledger.record_interview(self.ledger_path, "marco", "Marco", self.job, "2027-01-05T09:30")
        data = ledger.load(self.ledger_path)
        self.assertEqual([item["candidate_id"] for item in data["interviews"]], ["marco", "hanna"])

    def test_a_broken_ledger_is_refused(self):
        write(self.ledger_path, "[]")
        with self.assertRaises(core.InputError):
            ledger.load(self.ledger_path)


class CliTest(TempDirTest):
    def run_cli(self, argv):
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            code = cli.main(argv)
        return code, out.getvalue(), err.getvalue()

    def test_demo_prints_a_ranked_report(self):
        code, out, _ = self.run_cli(["demo"])
        self.assertEqual(code, 0)
        self.assertIn("1. Marco Bianchi", out)

    def test_match_json_is_parseable(self):
        code, out, _ = self.run_cli(
            ["match", "--candidates", str(DATA / "candidates"), "--job", str(DATA / "job-example.txt"), "--json"]
        )
        self.assertEqual(code, 0)
        payload = json.loads(out)
        self.assertEqual(payload["skill"], "candidate-match")
        self.assertEqual(payload["candidate_count"], 5)
        self.assertIn("reasons", payload["results"][0])

    def test_match_writes_the_report_to_a_file(self):
        out_path = self.path("report.json")
        code, _, _ = self.run_cli(
            [
                "match",
                "--candidates",
                str(DATA / "candidates"),
                "--job",
                str(DATA / "job-example.txt"),
                "--json",
                "--out",
                out_path,
            ]
        )
        self.assertEqual(code, 0)
        self.assertTrue(Path(out_path).exists())
        self.assertEqual(json.loads(Path(out_path).read_text(encoding="utf-8"))["matched_count"], 5)

    def test_apply_then_ledger(self):
        ledger_path = self.path("ledger.json")
        code, out, _ = self.run_cli(
            [
                "apply",
                "--candidates",
                str(DATA / "candidates"),
                "--job",
                str(DATA / "job-example.txt"),
                "--candidate",
                "marco",
                "--ledger",
                ledger_path,
                "--json",
            ]
        )
        self.assertEqual(code, 0)
        self.assertEqual(json.loads(out)["record"]["score"], 70)
        code, out, _ = self.run_cli(["ledger", "--ledger", ledger_path, "--json"])
        self.assertEqual(code, 0)
        self.assertEqual(json.loads(out)["application_count"], 1)

    def test_interview_time_is_validated(self):
        code, _, err = self.run_cli(
            [
                "interview",
                "--candidates",
                str(DATA / "candidates"),
                "--job",
                str(DATA / "job-example.txt"),
                "--candidate",
                "marco",
                "--at",
                "next tuesday",
                "--ledger",
                self.path("ledger.json"),
            ]
        )
        self.assertEqual(code, 2)
        self.assertIn("YYYY-MM-DDTHH:MM", err)

    def test_unknown_candidate_lists_the_known_ids(self):
        code, _, err = self.run_cli(
            [
                "apply",
                "--candidates",
                str(DATA / "candidates"),
                "--job",
                str(DATA / "job-example.txt"),
                "--candidate",
                "nobody",
                "--ledger",
                self.path("ledger.json"),
            ]
        )
        self.assertEqual(code, 2)
        self.assertIn("marco", err)

    def test_bad_candidate_folder_exits_two(self):
        code, _, err = self.run_cli(
            ["match", "--candidates", self.path("missing"), "--job", str(DATA / "job-example.txt")]
        )
        self.assertEqual(code, 2)
        self.assertIn("error:", err)


if __name__ == "__main__":
    unittest.main()
