# VIBRANZA // 27 — Staff Management Flutter App Implementation Guide

This document summarizes the Flutter client (`attendance-marker`), backend Django integration (`student-registration`), build/Docker commands, CI/CD workflow, and deployment configuration.

---

## 1. Architecture & Core Design

- **Client**: Flutter (`lib/`), Provider state management, Material 3 dark & high-contrast light themes (`VibranzaTheme`), `FlutterSecureStorage` token persistence, and `mobile_scanner` CameraX QR scanner.
- **Backend**: Django + DRF `/api/staff-app/...` endpoints backed by `StaffGroup` (shared username + Django hashed password + `filter_horizontal = ("assigned_events",)` + `can_day1_kitchen` / `can_day2_kitchen` in Django Admin), transactional `select_for_update` locks, and configurable `SiteConfiguration` meal/entry thresholds.
- **Configuration Policy**: Zero backend URLs are hardcoded in Dart (`lib/core/config/app_config.dart`). `AppConfig.apiBaseUrl` reads `String.fromEnvironment('API_BASE_URL', defaultValue: '')` injected by CI/CD builds (with no runtime server URL gear dialog).

---

## 2. Flutter Project Structure (`attendance-marker/`)

```text
├── .github/workflows/flutter-ci.yml         # CI/CD: analyze, test, URL lint check, APK build, GitHub Release
├── android/app/
│   ├── build.gradle.kts                     # minSdk 23, optional android/key.properties release signing
│   └── src/main/AndroidManifest.xml         # CAMERA & INTERNET permissions, clears traffic enabled for LAN testing
├── lib/
│   ├── app.dart                             # App root, Light/Dark themes, automatic stack unwind on 401 expiry
│   ├── main.dart
│   ├── core/
│   │   ├── config/app_config.dart           # AppConfig.apiBaseUrl (defaultValue: '') + normalizeBaseUrl
│   │   ├── network/api_client.dart          # Bearer HTTP client, UTF-8 bodyBytes decoding, offline/401/empty-URL guards
│   │   ├── network/api_exception.dart
│   │   ├── storage/token_storage.dart
│   │   └── theme/vibranza_theme.dart
│   ├── data/
│   │   ├── models/                          # staff_group, attendance_result, entry_result, kitchen_models, spot_registration_models
│   │   └── repositories/                    # auth_repository, event_duty_repository, kitchen_duty_repository
│   ├── state/                               # auth_controller, event_duty_controller, kitchen_duty_controller
│   └── ui/
│       ├── widgets/qr_scanner_view.dart
│       └── screens/                         # login, dashboard, event_duty, qr_scanner, attendance_result, spot_registration, school_entry, kitchen_duty, kitchen_result
└── test/widget_test.dart                    # Widget tests covering auth, permissions, QR, spot reg, kitchen, 401, offline & unconfigured URL
```

---

## 3. Permissions & Screen Modules

- **Event Duty** (`DashboardScreen` -> `EventDutyScreen`): Shown only when `assigned_events` is non-empty. Event selector shows only assigned events.
  - **QR Attendance Scanning**: Maps server validation status to `<VALID>` (green), `<ALREADY CHECKED IN>` (amber), or `<INVALID>` (red).
  - **Spot Registration**: Automatically appears whenever the selected assigned event permits spot registration; fee, ticket creation, and automatic `PRESENT` attendance run exclusively on Django.
  - **School Entry Gate (₹100 Check)**: For Day 1 / School-compatible events, verifies `entry_fee_paid` on the server and records atomic `entry_verified` + group attribution.
- **Kitchen Duty** (`DashboardScreen` -> `KitchenDutyScreen`): Shown when `can_day1_kitchen` or `can_day2_kitchen` is enabled, rendering only Day 1 UI, only Day 2 UI, or both dynamically based on group permissions.
  - **Day 1 – School Festival** & **Day 2 – College Festival**: Evaluates server-side eligibility for the scanned ticket holder (`Participant`) (excluding soft-deleted, cancelled, and concert-only registrations while counting competitions where the `Participant` appears as a leader or team member) -> renders `FREE MEAL`, `PAID MEAL`, `NOT ELIGIBLE`, or `ALREADY CLAIMED`.
  - Meals are claimed strictly on `Participant` via atomic backend write after staff explicitly taps **CONFIRM MEAL GIVEN**.

---

## 4. API Endpoints Consumed

- `POST /api/staff-app/auth/login/`
- `GET /api/staff-app/auth/me/`
- `POST /api/staff-app/auth/logout/`
- `GET /api/staff-app/events/`
- `POST /api/staff-app/attendance/scan/`
- `POST /api/staff-app/attendance/verify/`
- `GET /api/staff-app/events/<id>/attendance/`
- `POST /api/staff-app/spot-registration/`
- `POST /api/staff-app/entry/check/`
- `POST /api/staff-app/entry/confirm/`
- `GET /api/staff-app/kitchen/config/`
- `POST /api/staff-app/kitchen/validate/`
- `POST /api/staff-app/kitchen/confirm-meal/`

---

## 5. Development, Docker APK Builder & CI/CD

### Build-Time Environment Configuration

- **Android Emulator**: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/`
- **Physical Phone on LAN**:
  Ensure Django runs with `python3.14 manage.py runserver 0.0.0.0:8000` and includes the host LAN IP in `backend/.env` `ALLOWED_HOSTS`, then build:
  `flutter build apk --release --dart-define=API_BASE_URL=http://<LAN_IP>:8000/api`
- **Production**:
  `flutter build apk --release --dart-define=API_BASE_URL=https://your-production-domain/api/`

### Docker APK Builder

```powershell
docker run --rm `
  -v D:/study/work/eventpage/attendance-marker:/app `
  -v vibranza-gradle-cache:/root/.gradle `
  -v vibranza-sdk-ndk:/opt/android-sdk-linux/ndk `
  -v vibranza-sdk-cmake:/opt/android-sdk-linux/cmake `
  -w /app ghcr.io/cirruslabs/flutter:latest `
  sh -c "git config --global --add safe.directory /app && flutter pub get && flutter build apk --release --dart-define=API_BASE_URL=http://192.168.1.7:8000/api"
```

### GitHub Actions CI/CD (`.github/workflows/flutter-ci.yml`)

- **`analyze-and-test`**: Blocks hardcoded local/LAN IPs in `lib/`, runs `flutter analyze --fatal-infos`, and runs `flutter test`.
- **`verify-android-pr`**: Compiles APK on pull requests.
- **`build-release-apk`**: Runs on pushes (`main`/`master`/`v*`) and `workflow_dispatch`; **requires** GitHub variable `vars.API_BASE_URL` (or `api_base_url` input), optionally loads Android release keystore from `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, and uploads `vibranza-staff-app-release.apk` + `.sha256`.
- **`publish-release`**: Publishes a GitHub Release on `v*` tags or when `create_release: true` is dispatched.
