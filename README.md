# Job UI App

A Flutter recruitment app UI: animated splash, job type selection, a recruiter home with tasks, and a swipe profile card. Everything is static sample data, there is no backend, and the buttons that would hire, chat or save are not wired yet.

## Screenshots

Captured from the web build at a phone-sized viewport.

| Splash | Job type | Home | Swipe profile |
|---|---|---|---|
| ![Splash](docs/screenshots/splash.png) | ![Job type](docs/screenshots/job_type.png) | ![Home](docs/screenshots/home.png) | ![Swipe profile](docs/screenshots/swipe_profile.png) |

## Features

- Splash screen with animated profile photos (`phlox_animations`)
- Choose the job type: find a job or find an employee (state with `get`)
- Home with greeting, applications banner and a To Do / Completed task tabs
- Swipe profile screen for candidates
- Floating bottom navigation (`floating_bottom_navigation_bar`), page transitions (`page_transition`), responsive sizing (`flutter_screenutil`)

Only the first bottom navigation tab (Home) has a screen so far. The other tabs are empty placeholders. The swipe profile opens from the applications banner on Home.

## Run

```bash
flutter pub get
flutter run
```

## Test and build

```bash
flutter analyze
flutter test
flutter build apk --debug
```

CI (`.github/workflows/flutter.yml`) runs analyze, tests, a web build and a debug APK build, and uploads the APK as the `job-ui-debug-apk` artifact.

## License

MIT, see [LICENSE](LICENSE).
