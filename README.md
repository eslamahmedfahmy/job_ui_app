# job_ui_app

A Flutter recruitment app. Everything runs on the device: there is no backend, no account and no network call. Data is saved locally with `shared_preferences`.

**The part built for other people's agents is [`skill/`](skill/SKILL.md):** a self-contained, offline candidate-matching skill (Python 3, standard library only) that reads a folder of candidate files and a job description and prints a ranked match report with the reasons. The app below is the demo; the skill is the tool. See [The skill](#the-skill-skill).

## What works

- **Splash and job type**: pick "find a job" or "find an employee". The choice is saved.
- **Home**: live count of pending applications, your name, and a task list. Add a task with "+", mark it done with the check icon, swipe to delete or complete, and switch between To Do and Completed.
- **Swipe profiles**: swipe right (or tap the check) to shortlist, swipe left (or tap the cross) to reject. Tap the name to open the candidate.
- **Candidate profile**: about, skills, experience. "Hire" marks the candidate as hired. "Chat" opens the thread.
- **Chat**: a thread per candidate. Messages you send are saved. There are no replies, because there is no server.
- **Interviews**: schedule an interview with a candidate using date and time pickers, and delete it later.
- **Candidates**: all candidates with a status filter (all, pending, shortlisted, rejected, hired).
- **Settings**: edit your name, change the job type, switch notifications, reset all data.

## The skill (`skill/`)

`skill/` is the same idea as a tool an agent can run: it reads candidate profiles from a folder of JSON files, reads a job description, and prints a ranked match report with the reason for every score. It is deterministic and offline, and it needs only Python 3.8 or newer - no Flutter, no Dart, no account, no network.

```
cd skill
python3 skill.py demo
python3 skill.py match --candidates ./candidates --job ./job.txt --json
```

`skill/SKILL.md` is the full description: commands, file formats, output shape, scoring and limits. The five people in this app are the same five files in `skill/data/candidates/`, and `test/core_parity_test.dart` fails if the app and the skill drift apart.

## Honest limits

- The five candidates are fictional sample data. Their photos are the stock images bundled in `assets/`.
- Chat is one-sided and local. Notifications are shown inside the app only, no push notifications are sent.
- Android APK build is done by CI (`.github/workflows`, artifact `job-ui-debug-apk`). It has not been run on a device by the author of this change.
- Three naming lints (`constant_identifier_names`, `non_constant_identifier_names`, `camel_case_types`) are turned off in `analysis_options.yaml`, because the original code uses snake_case names.
- The app does not run the skill's matcher. The scoring lives in `skill/`; the app keeps the same five people and a test checks they still match.

## Run

```
flutter pub get
flutter run
flutter test
flutter analyze
```

## Screenshots (web build, sample data)

| Splash | Job type | Home |
|---|---|---|
| ![](docs/screenshots/01_splash.png) | ![](docs/screenshots/02_job_type.png) | ![](docs/screenshots/03_home.png) |

| Swipe | Chat | Interviews |
|---|---|---|
| ![](docs/screenshots/04_swipe_profiles.png) | ![](docs/screenshots/05_chat_list.png) | ![](docs/screenshots/06_interviews.png) |

| Candidates | Settings | Profile |
|---|---|---|
| ![](docs/screenshots/07_candidates.png) | ![](docs/screenshots/08_settings.png) | ![](docs/screenshots/06_candidate_hired.png) |

| Chat thread |
|---|
| ![](docs/screenshots/09_chat_thread.png) |

## License

MIT
