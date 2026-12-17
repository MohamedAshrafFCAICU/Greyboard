# GREYBOARD — FLUTTER MOBILE ARCHITECTURE & AGENT INSTRUCTION

> **Scope & Authority:** This document is the single canonical engineering specification for the **Greyboard** Flutter mobile application (`apps/mobile/grey_board`, Git branch `/Flutter-App`), built on top of `flutter_starter` and targeting the existing **FCAI.Greyboard.API** (.NET Clean Architecture backend, `services/api`).
> **Hard Boundary:** This is a **Flutter-Only** project. Do **NOT** modify `services/api`, `services/ai`, or `apps/web`. All mobile code adapts strictly to the existing backend wire contracts documented in Sections 6 and 11.

---

## Section 1: Locked Project Configuration

| Setting | Locked Value | Notes |
| :--- | :--- | :--- |
| **Project Display Name** | `Greyboard` | Human-readable app name across launcher, UI, and error fallbacks |
| **Dart Package Name** | `grey_board` | `name: grey_board` in `apps/mobile/grey_board/pubspec.yaml`; imports use `package:grey_board/...` |
| **Org / Native Package ID** | `com.fcai.greyboard` | Android `namespace` & `applicationId`, Kotlin package, MethodChannel prefix, iOS `PRODUCT_BUNDLE_IDENTIFIER` |
| **Backend Stack** | `ASP.NET Core` (.NET Clean Architecture, EF Core, ASP.NET Identity, FluentValidation) | Dual validation error formats (`List` + `Map`), `ClockSkew = Zero`, live DB session validation |
| **Backend Base Path** | `/api` *(NOT `/api/v1`)* | Route quirk: `api/course/...` (singular) on most controllers, `api/courses/{courseId:guid}/...` (plural) on Quiz & ViolationCapture |
| **Static Media Base** | Base origin without `/api` (e.g. `http://10.0.2.2:5112`) | Prepended to relative paths like `/uploads/profile-pictures/...` |
| **Default Locale** | `en` | Supported locales: `en` (LTR) and `ar` (RTL) |
| **Language Switcher Placement** | **Settings Only** | **NEVER** place `LanguageToggleButton` in any AppBar, Drawer header, or Shell topbar |
| **Currency Code** | `NONE` | Academic LMS (no financial transactions) |
| **Shell Topology** | `MODE_B_HYBRID_DESKTOP_SIDEBAR` | Mobile-only target with tablet & landscape-tablet (`>= 1024px`) permanent sidebar layouts |
| **Storage Partition Mode** | `USER_SCOPED` | AES-256 encrypted Hive boxes suffixed `_<userId>` with mandatory **Wipe-on-Logout / Revocation / Unenroll** |
| **Auth Mode** | `JWT_REFRESH` | Bearer JWT (15m prod / 30m dev) + 7-day rotating Refresh Token + Google (`provider: 2`) & Microsoft (`provider: 1`) OIDC SSO |
| **Offline Strategy** | **3-Tier Security-Bounded Model B** (Online-First Writes + Encrypted SWR Read-Cache) | Plug-in A (Offline Outbox) is **REMOVED**; zero-cache for live quizzes, QR, violation captures, plagiarism raw reports, and admin |
| **Theme Switching Rule** | **AppBar: Light <-> OLED only** (NO normal dark mode); **Settings: Signature Themes** | Light theme extracted from `apps/web` as-is; OLED derived directly from Light on `#000000` |

### Active Plug-ins & Domain Modules

| Module | Status | Implementation Mandate |
| :--- | :--- | :--- |
| **Plug-in B — Biometric App Lock** | **ACTIVE** | `AppLockCubit`, `IBiometricService`, `BiometricLockOverlay`, `BiometricLockCard`, `FlutterFragmentActivity` |
| **Plug-in C — Local Notifications** | **ACTIVE** | `INotificationService`, `NotificationService`, `NotificationsPreferenceCard`, Android desugaring, launch intent clearing |
| **Plug-in D — FCM Push Hook** | **ACTIVE (No-Op Safe)** | `IFcmPushService`, `FcmPushService` (degrades gracefully until Firebase native configs are provisioned) |
| **Plug-in E — Remote Endpoint Failover** | **ACTIVE** | `RemoteEndpointService`, `FailoverInterceptor` (configured via env/manifest URL later; backend untouched) |
| **Plug-in F — Multipart Media Upload** | **ACTIVE** | `MultipartUploadHelper`, `MediaFileValidator`, `VideoDurationReader`, `MediaLimits` (video cap raised to **500 MB**) |
| **RBAC & Admin API Lock** | **ACTIVE** | `RbacGuard<TRole>` + `normalizePath`, Dual Role Shells (User vs Admin), Client-Side Admin API Lock |
| **Drawer Favorites** | **ACTIVE** | `DrawerFavoritesCubit` for pinning favorite courses in the navigation drawer/sidebar |
| **Social Auth SSO (Google + Microsoft)** | **ACTIVE** | Both `provider: 2` (Google) and `provider: 1` (Microsoft) passing OIDC ID Token JWT to `/api/auth/login/external` |
| **Timer & Proctoring Anti-Cheat** | **ACTIVE** | Wall-clock countdown + 120s grace period, continuous camera/audio recording, `AppLifecycleNotifier` immediate termination, WakeLock |
| **PDF Document Export** | **ACTIVE** | Pure-Dart PDF generator offloaded via `compute()` isolate + `printing` |
| **OS Home Screen Widgets** | **ACTIVE** | `home_widget`, fail-closed `widget_is_authenticated: false`, non-exported Android `BroadcastReceiver`, 1500ms deep-link dedup |

---

## Section 2: Phase 0 — In-Place Customization, Rename & Strip Playbook

The template already resides in `apps/mobile/grey_board` on branch `/Flutter-App`. Execute every step below in order before building Feature 1.

### 2.1 Strip Disabled Plug-ins & Unused Template Code

1. **Remove Plug-in A (Offline-First Outbox Engine):**
   - **Delete files:**
     - `lib/core/sync/pending_mutation.dart`
     - `lib/core/sync/sync_service.dart`
     - `lib/core/widgets/app_sync_status_badge.dart`
   - **KEEP:** `lib/core/sync/async_lock.dart` (required by `StorageService`).
   - **Clean references:** Remove `Optional Plug-in A` (`SyncService`) from `lib/core/di/injection_container.dart`; remove `SyncService` hooks/parameters from `lib/main.dart`, `lib/app.dart`, `lib/core/services/session_manager.dart`, `lib/core/services/storage_service.dart` (outbox/FIFO queue methods only — keep encrypted user box registry and `AsyncLock`), and `test/helpers/mocks.dart`.
2. **Remove Guest Mode (`GUEST_MODE_ENABLED = DISABLED`):**
   - **Delete files:**
     - `lib/core/widgets/guest_feature_guard.dart`
     - `lib/core/widgets/guest_locked_view.dart`
   - **Clean references:** Remove `'guest'` Hive partition auto-opening and guest fallback paths from `StorageService`, `SessionManager`, `AppRouter`, and `injection_container.dart`. Unauthenticated users strictly land on `/login`.
3. **Do NOT add** SignalR/WebSocket packages, gamification engines, or hierarchical Markdown tree engines.

### 2.2 Rename Package, Native IDs, Channels & Configs

| Area | Exact Files to Update | Mandatory Phase 0 Action |
| :--- | :--- | :--- |
| **Dart Package & Imports** | `pubspec.yaml`, `lib/**`, `test/**`, `tool/main_preview.dart` | Verify `name: grey_board` and update `description:` to Greyboard LMS. Replace every `package:flutter_starter/` -> `package:grey_board/` and `FlutterStarter` -> `Greyboard` across `lib/`, `test/`, and `tool/`. |
| **Android Native** | `android/app/build.gradle.kts`, `android/app/proguard-rules.pro`, `android/app/src/main/AndroidManifest.xml`, `MainActivity.kt` | Change `namespace` and `applicationId` to `com.fcai.greyboard`. Update `proguard-rules.pro` to `-keep class com.fcai.greyboard.** { *; }`. Move `MainActivity.kt` into `android/app/src/main/kotlin/com/fcai/greyboard/MainActivity.kt`, update `package com.fcai.greyboard`, delete the old `com/ch1b1/...` directory. Update `android:label="Greyboard"` in `AndroidManifest.xml`. Keep `FlutterFragmentActivity` (required for Plug-in B). |
| **MethodChannels & Notification Channels** | `MainActivity.kt`, `lib/core/theme/native_theme_bridge.dart`, `lib/core/services/notification_service.dart`, `lib/core/services/optional/fcm_push_service.dart` | Rename `com.ch1b1.flutter_starter/theme` -> `com.fcai.greyboard/theme`, `com.ch1b1.flutter_starter/notifications_launch` -> `com.fcai.greyboard/notifications_launch`, `flutter_starter_native_theme` -> `greyboard_native_theme`, and `flutter_starter_high_importance_channel` -> `greyboard_high_importance_channel`. |
| **iOS Native** | `ios/Runner/Info.plist`, `ios/Runner.xcodeproj/project.pbxproj` | Set `PRODUCT_BUNDLE_IDENTIFIER` to `com.fcai.greyboard`, `CFBundleDisplayName` & `CFBundleName` to `Greyboard`. Keep `CADisableMinimumFrameDurationOnPhone = true` and `NSFaceIDUsageDescription`. Add camera/microphone usage descriptions (`NSCameraUsageDescription`, `NSMicrophoneUsageDescription`) for QR scanning and quiz proctoring. |
| **API & Media Constants** | `lib/core/constants/api_constants.dart`, `lib/core/constants/media_limits.dart` | Update `api_constants.dart` default dev base URL to `http://10.0.2.2:5112` and base path to `/api` (remove `/api/v1`). Update `media_limits.dart`: profile picture `5 MB`, image/audio `10 MB`, quiz question image `20 MB`, docs `30 MB`, general files `50 MB`, video/proctoring `500 MB`. |
| **Theme Engine Customization** | `lib/core/theme/{app_colors,theme,theme_state,theme_cubit,native_theme_bridge}.dart`, `lib/core/widgets/settings/appearance_card.dart` | Monochrome palette aligned with `apps/web` (`#0F1117` Light primary, `#F5F6F8` canvas, `#FFFFFF` cards/inputs; derived `#000000` OLED with `#FAFAFA`/`#09090B` primary CTA; zero `#3B82F6` brand accent). **Remove `darkGray` (normal dark mode)** completely. Wire `ThemeCubit.toggleLightOled()` to the AppBar toggle so AppBar switches strictly `light <-> dark (OLED)`. Keep optional signature palettes collapsible inside Settings (`AppearanceCard`). |
| **Localization & Bilingual Fallback** | `lib/core/utils/localized_field_resolver.dart` (NEW), `lib/core/utils/dio_error_parser.dart`, `lib/core/l10n/app_en.arb`, `lib/core/l10n/app_ar.arb` | Create `LocalizedFieldResolver` (Section 9.2). Upgrade `DioErrorParser` to support both ASP.NET `List` and `Map` validation error formats and localize all error messages in EN & AR. Remove `LanguageToggleButton` from any AppBar/Shell; keep language selection strictly in Settings. |
| **Native Splash** | `flutter_native_splash.yaml`, `assets/icons/` | Configure Greyboard light/OLED splash colors (`#FFFFFF` / `#000000`) and run `dart run flutter_native_splash:create`. **Native OS splash only — NEVER build a Flutter splash route.** |
| **Env & Secrets** | `.env.example`, `android/key.properties.example` | Keep `.env` out of git and **NEVER** list `.env` under `pubspec.yaml` `assets:`. |

### 2.3 Phase 0 Mandatory Verification Exit Gate

Do **NOT** begin Feature 1 until ALL 6 commands exit with code `0` inside `apps/mobile/grey_board`:

```powershell
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test --no-pub
flutter build apk --debug
```

---

## Section 3: Core Architectural Pillars & Tech Stack

### 3.1 Toolchain & Package Baseline

- **SDK Constraints:** `sdk: ^3.14.0`, `flutter: ">=3.50.0"`
- **Core UI & Architecture:** `material_ui: ^1.11.1`, `cupertino_ui: ^1.11.7`, `cupertino_icons: ^2.0.0`, `shimmer: ^4.0.0`, `flutter_bloc: ^9.1.1`, `get_it: ^9.3.0`, `dartz: ^0.10.1`, `equatable: ^3.0.0`, `collection: ^1.19.1`
- **Routing & Networking:** `go_router: ^18.1.4`, `dio: ^5.11.1`, `connectivity_plus: ^7.3.2`, `uuid: ^4.6.0`
- **Persistence & Security:** `hive_ce: ^2.24.0`, `hive_ce_flutter: ^2.6.0`, `flutter_secure_storage: ^11.2.0`, `path_provider: ^2.1.6`
- **Active Plug-ins:** `local_auth: ^3.0.2` (B), `flutter_local_notifications: ^23.0.3` + `timezone: ^0.11.2` + `flutter_timezone: ^5.1.1` (C), `firebase_core: ^5.2.0` + `firebase_messaging: ^17.1.0` (D), `image_picker: ^1.2.4` (F)
- **Greyboard Domain Packages (Add When Feature Requires Them):**
  - SSO & Deep Links: `google_sign_in`, `flutter_web_auth_2` (Microsoft OIDC), `app_links`
  - Attendance QR: `mobile_scanner`, `qr_flutter`
  - Files, Media & Export: `file_picker`, `syncfusion_flutter_pdfviewer`, `video_player: ^2.14.1`, `open_filex`, `share_plus`, `pdf`, `printing`
  - Quiz Proctoring: `camera`, `wakelock_plus`
  - Live Sessions: `webview_flutter: ^4.14.1` (`webview_flutter_android`, `webview_flutter_wkwebview`)
  - Home Widgets: `home_widget`

### 3.2 Flutter 3.50 Decoupled UI Standard

- Always import `package:material_ui/material_ui.dart` and `package:cupertino_ui/cupertino_ui.dart`.
- **NEVER** import the deprecated monolithic `package:flutter/material.dart` or `package:flutter/cupertino.dart` in `lib/`, `test/`, or `tool/`.
- Always pass `appLocalizationsDelegates` from `lib/core/l10n/l10n_extension.dart` to `MaterialApp.router`.

### 3.3 Clean Architecture, Functional Errors & State Management

- **Dependency Rule:** `Presentation -> Domain <- Data`. Domain is 100% pure Dart (zero Flutter, `material_ui`, `dio`, or `hive_ce` imports).
- **Value Equality:** Always `extends Equatable` (`equatable ^3.0.0`).
- **Functional Errors:** Strictly `dartz` `Either<Failure, T>`. Never mix `fpdart`.
- **BLoC vs. Cubit:**
  - Use **BLoC** for multi-event CRUD, pagination, search, request-epoch cancellation, and complex async flows (`AuthBloc`, `CoursesBloc`, `AnnouncementsBloc`, `ClassworkBloc`, `QuizRunnerBloc`, `AdminUsersBloc`, etc.).
  - Use **Cubit** for simple preferences, toggles, and single-axis UI state (`ThemeCubit`, `LocaleCubit`, `AppLockCubit`, `DrawerFavoritesCubit`).
- Attach `const AppBlocObserver()` strictly in `kDebugMode` inside `lib/main.dart`.
- Use `FieldUpdate<T>` (`lib/core/utils/field_update.dart`) in `copyWith` whenever a nullable field must distinguish "omitted" from "explicitly cleared to `null`".

### 3.4 Hybrid Dual-Tier DI Lifecycle (`GetIt` `sl`)

Centralized in `lib/core/di/injection_container.dart`. Strict registration order:
1. Core infrastructure (`FlutterSecureStorage`, `ITokenStorage`, `Connectivity`, `AuthEventBus`, `INetworkInfo`, `StorageService`, `ApiClient`, `SessionManager`, `AppLifecycleNotifier`, `AutoRefreshController`, `AppRouter`) + Active Plug-ins (B, C, D, E, F).
2. Feature Data Sources (`registerLazySingleton`).
3. Feature Repositories (`registerLazySingleton` + `SessionManager.registerHydrationReset`).
4. Feature Use Cases (`registerLazySingleton`).
5. State Holders:
   - **Global Root Tier (`registerLazySingleton`):** `ThemeCubit`, `LocaleCubit`, `AppLockCubit`, `AuthBloc`, `NotificationsBloc`, `DrawerFavoritesCubit`.
   - **Feature Screen Tier (`registerFactory`):** Standard feature BLoCs/Cubits so pushed routes get fresh state and release memory on pop.

### 3.5 Encrypted Hive CE Storage & Web-Safe Platform Checks

- Backed by `hive_ce` + `hive_ce_flutter` (NEVER legacy Hive v2).
- **JSON-Only `Box<String>`:** Serialize all entities via `json.encode`/`json.decode`. **NEVER** use `@HiveType`, `HiveObject`, or binary `TypeAdapter`s.
- **AES-256 Encryption:** `StorageService.initEncryption(secureStorage)` loads/generates a 32-byte key in `FlutterSecureStorage` (`StorageKeys.hiveEncryptionKey`), wraps boxes with `HiveAesCipher`, and automatically recreates corrupt/key-mismatched boxes.
- **Concurrency:** Box open/close/switch/wipe operations serialize through `_lifecycleLock` (`AsyncLock`).
- **Platform Checks:** Prefer `!kIsWeb && defaultTargetPlatform == TargetPlatform.android` over `dart:io` `Platform.isAndroid` so unit tests and cross-platform code remain safe.

---

## Section 4: 3-Tier Offline Security Architecture & Layer-by-Layer Protocol

### 4.1 Greyboard's 3-Tier Offline Security Model

Because Greyboard enforces live DB session revocation, private course enrollments, and proctored exam security, every feature MUST be classified into one of these 3 tiers:

1. **Tier 1 — Zero-Cache / Online-Only (Strictly Memory-Only):**
   - **Applies to:** Live Quiz Taking & Proctoring (`/take`), Live Session Rooms (`/live-sessions/:sessionId/room`, `JoinLiveSessionInfo` / Jitsi JWTs), Live Session Violation Logs (`LiveSessionViolation`), Attendance QR Generation & Scanning, Proctoring Violation Captures & Raw AI Cheating Reports, Plagiarism Raw Reports, Auth/SSO/Security, Course Join/Enrollment Mutations, and the entire Admin Panel.
   - **Rules:** Never write Tier 1 payloads to Hive or public storage. Wipe live quiz questions/answers from memory immediately on submit, exit, or backgrounding. `_violationsRamCache` in `CourseLiveSessionsRepositoryImpl`, `_plagiarismReportRamCache` in `CourseAssignmentsRepositoryImpl`, and `_quizDetailRamCache` (`useRamCache: true` instructor-edit only), `_quizSubmissionsRamCache`, `_quizSubmissionDetailRamCache`, `200 OK`-only `_cheatingReportRamCache` (never caching `404 Report Not Ready Yet`), `_violationCapturesRamCache`, and `_violationCaptureBytesRamCache` (`ResponseType.bytes`) in `CourseQuizzesRepositoryImpl` stay strictly in RAM per session, never persist to Hive, and clear on refresh, delete, purge, `clearProctoringSessionCaches` (`QuizSubmissionsBloc.close()`), and `logoutAndWipe()`.
2. **Tier 2 — Encrypted SWR Read-Cache + Rule 10 + Guarded Foreground Auto-Refresh (Online-First Writes):**
   - **Applies to:** Enrolled/Archived Courses, Course Details, Announcements, Comments, Modules/Content metadata, Assignments & Student Submission metadata (`assignments_box`), safe Quiz list metadata (`quizzes_box`, zero questions/options/correct answers/attempts/proctoring data), safe Live Session list metadata (`live_sessions_box`, zero JWTs or violation reports), Grades, Attendance history, People, Personal & Course Calendars, Notifications, and User Profile.
   - **0ms Cache & Zero-Flash Seeding:** `getCached*()` NEVER awaits `networkInfo.isConnected`. Implement `SyncCachedRepository<T>` (`getCachedSync()` returning `SyncCacheSnapshot<T>`) so BLoCs/Cubits seed initial `Loaded` state synchronously (`0ms`, including `AnnouncementCommentsCubit` via `announcement_comments_box`, `ClassworkBloc` via `assignments_box`, `CourseQuizzesBloc` via `quizzes_box`, `AssignmentSubmissionsBloc` & `QuizSubmissionsBloc` via session-scoped RAM caches eliminating skeleton flashes on revisit, and `SecureAttachmentViewerScreen` via `SecureAttachmentService.getCachedSync`).
   - **Rule 10 Fetch-Once-Per-Session Hydration:** Track hydrated scopes prefixed by active user (`'${storageService.activeUserId}::$scopeKey'`, plus `_hydratedMySubmissionScopes` in `CourseAssignmentsRepositoryImpl` & `hydratedDetailIds`/`hydratedMySubmissionIds` in `ClassworkBloc` so student re-expands/post-submit trigger `0` redundant `GET`s until pull-to-refresh). Deduplicate concurrent fetches synchronously (`_inFlightGet = future;` before the first `await`, plus `_inFlightForceRefreshEnrolled`, `_inFlightForceRefreshArchived`, and `_inFlightForceRefreshCourseDetails` coalescing concurrent `forceRefresh: true` calls). Abort and discard responses if `storageService.activeUserId` changed mid-flight.
   - **Tier 2 SWR Read-Cache & Refresh Sync:** `notifications_box` (`StorageKeys.notificationsBox`), `personal_calendar_box`, and course boxes follow Rule 10 fetch-once-per-session hydration with synchronous `0ms` seeding and reactive streams. On `NotificationsBloc`, `NotificationsRefreshBus` (`lib/core/services/notifications_refresh_bus.dart`, `5s` default throttle, `30s` throttle on `AppLifecycleNotifier.onResumed`) triggers quiet `NotificationsRefreshRequested` syncs from `CoursesScreen` / `CalendarScreen` pull-to-refresh and non-Admin foreground resume (full guarded 15s `AutoRefreshController` deferred to Wave A2).
   - **Online-First Mutations:** Dispatch all Create/Update/Delete requests directly to the REST API with 0ms per-row optimistic locks (`updatingIds` / `deletingIds`), patch the local Hive cache in-place on `2xx` (e.g. `patchCourseStudentCount(courseId, 0)` on partial `deletePeople: true` prior to a single coalesced background safety `GET`, `ICourseRepository.syncCourseStudentCount` updating `course_details_box` + `courses_box` + `archived_courses_box` after student accept/promote/remove, `PUT /api/course/{id}` patching, zero-extra-`GET` announcement `POST`/`PUT`/`DELETE` & comment mutations updating `announcements_box` + `announcement_comments_box`, `assignments_box` / `quizzes_box` + RAM cache patching on assignment & quiz CRUD/submission/grading/publish/plagiarism status, `course_attendance_box` patching on QR generation/manual add/scan removal/topic delete/publish/self-heal, `course_grades_box` in-place score/total-points/reorder patching with proportional rescaling, `live_sessions_box` create/start/end/delete + moderator `Scheduled -> Live` auto-patch on `/join`, and `course_calendar_box` / `personal_calendar_box` patching on `create`, `updateSingle`/`updateSeries`, `deleteSingle`/`deleteSeries`), and broadcast lightweight repository change streams (`deletedIds`, `updatedItems`, `courseDetailUpdates`, `announcementsUpdates`, `assignmentsUpdates`, `quizzesUpdates`, `peopleUpdates`, `attendanceUpdates`, `gradesUpdates`, `calendarUpdates`, `liveSessionsUpdates`) instead of triggering full reloads via `box.watch()`. Assignment and quiz mutations call `CourseCacheSecurityPurger.notifyCourseCalendarInvalidated(courseId)` (`calendarInvalidatedEvents` subscribed lazily by `CourseCalendarRepositoryImpl` and `CalendarRepositoryImpl`), while Classwork grading/publishing/delete mutations, Attendance mutations, and selective `deleteClasswork`/`deleteAttendance`/`deletePeople` call `CourseCacheSecurityPurger.notifyCourseGradesInvalidated(courseId)` (`gradesInvalidatedEvents` subscribed lazily by `CourseGradesRepositoryImpl`) to clear Rule 10 hydration flags only (zero eager background `GET`s, zero cross-feature imports). `StorageKeys.personalCalendarBox` (`personal_calendar_box`, registered in `StorageService`) caches unfiltered `GET /api/calendar` aggregated snapshots (`0ms` sync seeding, Rule 10 + `_inFlightLoad`, and reactive cross-course event pruning whenever `CourseCacheSecurityPurger.coursePurgedEvents` or `calendarPurgedEvents` fires).
3. **Tier 3 — Restricted Course Offline Security Lock:**
   - **User-Scoped AES-256 Boxes:** All cached boxes are suffixed `_<userId>` and encrypted (including `announcements_box`, `announcement_comments_box`, `assignments_box`, `quizzes_box`, `live_sessions_box`, `course_content_box`, `course_people_box`, `course_attendance_box`, `course_calendar_box`, `course_grades_box`, `pdf_reader_state_box`, `media_player_state_box`, and `offline_vault_index_box`). `StorageKeys.assignmentsBox` (`assignments_box`, registered via `storageService.registerUserBox`) caches per-course assignment metadata & own student submissions; `StorageKeys.quizzesBox` (`quizzes_box`, registered in `StorageService`) caches strictly safe `CourseQuiz` list metadata only (`0` questions, options, correct answers, active attempts, or proctoring data); `StorageKeys.liveSessionsBox` (`live_sessions_box`) caches strictly safe `CourseLiveSession` list metadata (`0` Jitsi JWTs or violation reports); `StorageKeys.coursePeopleBox` (`course_people_box`) caches per-course roster & waitlist snapshots (`0ms` sync seeding, Rule 10 + `_inFlightLoads`, in-place mutation patching). `StorageKeys.courseAttendanceBox` (`course_attendance_box`) and `StorageKeys.courseGradesBox` (`course_grades_box`) cache role-validated snapshots only (`isStudentView` match, `0ms` sync seeding, Rule 10 + `_inFlightLoads`); `GeneratedAttendanceQr` stays strictly Tier-1 memory-only and clears on dialog dismiss, purge, or logout. `StorageKeys.courseCalendarBox` (`course_calendar_box`) caches unfiltered per-course calendar event lists (`GET /api/course/{courseId}/calendar` for exact tab pill counts & timezone safety, `0ms` sync seeding, Rule 10 + `_inFlightLoads`, and in-place CRUD patching). `StorageKeys.courseContentBox` (`course_content_box`) stores lightweight module/material JSON metadata only (0ms sync seeding, Rule 10 + `_inFlightLoads`, zero-extra-`GET` in-place patching) — never binaries. `StorageKeys.mediaPlayerStateBox` (`media_player_state_box`) stores playback positions keyed by `<courseId>::<scope>::<itemId>` and clears entries on completion (`>= 97%` or final `3s`). `StorageKeys.offlineVaultIndexBox` (`offline_vault_index_box`) stores per-course `.gbenc` offline vault manifests (saved tabs, item counts, sizes, timestamps — never plaintext bytes).
   - **Enrollment-Diff & `403`/`404` Auto-Purge (`CourseCacheSecurityPurger` + `CourseForbiddenClassifier`):** Whenever unfiltered `GET /api/course/enrolled` or `/archived` succeeds (or any course endpoint returns genuine revocation `403`, `404`, or `400 CourseDeleted`), `CourseCacheSecurityPurger` (`lib/core/services/course_cache_security_purger.dart`) diffs cached `courseId`s against active enrollments and **immediately purges** stale records from `courses_box` / `archived_courses_box`, `course_details_box` (`StorageKeys.courseDetailsBox` — cross-box safe: evicted only when absent from **both** `courses_box` and `archived_courses_box`), `announcements_box`, `announcement_comments_box`, `assignments_box`, `quizzes_box`, `live_sessions_box`, `course_content_box`, `course_people_box`, `course_attendance_box`, `course_calendar_box`, `course_grades_box`, `pdf_reader_state_box`, `media_player_state_box`, `offline_vault_index_box`, `greyboard_previews/<userId>/<courseId>/` (`content/`, `announcements/`, & `classwork/`), and `greyboard_vault/<userId>/<courseId>/` (`content/`, `announcements/`, & `classwork/`), while broadcasting on `courseRemovedEvents` / `coursePurgedEvents` / `announcementsPurgedEvents` / `classworkPurgedEvents` / `liveSessionsPurgedEvents` / `contentPurgedEvents` / `peoplePurgedEvents` / `attendancePurgedEvents` / `calendarPurgedEvents` / `gradesPurgedEvents` / `materialsEvictedEvents` (also triggered via `purgeCourseContent`, `purgeCourseAnnouncements`, `purgeCourseClasswork` [which also invokes `purgeVaultScope(courseId, 'classwork')`], `purgeCourseLiveSessions`, `purgeCoursePeople`, `purgeCourseAttendance`, `purgeCourseCalendar`, `purgeCourseGrades`, `purgeMaterials`, `purgeVaultScope`, `purgeVaultItems`, and `purgeCourseVault` on selective `DELETE /api/course/{id}?deleteAnnouncements=true`, `?deleteClasswork=true`, `?deleteContent=true`, `?deletePeople=true`, `?deleteCalendar=true`, `?deleteGrades=true`, or `?deleteAttendance=true`, wired to `SecureAttachmentService.evictAttachment`, `SecureMediaPreviewService` transfer cancellation, `EncryptedCourseVaultService` [subscribing to `classworkPurgedEvents` alongside content/announcements/materials], and scope-isolated preview/position/vault cleanup). **`CourseForbiddenClassifier` Guard:** All course remote data sources plus attachment/media/vault download services run `CourseForbiddenClassifier` and `CourseForbiddenClassifier.tryReadResponseBodyJson` (for `ResponseType.stream` error streams) *before* throwing `CourseAccessRevokedException` or purging caches, keeping non-revocation `403`s (`DEVICE_LOCKED`, `DEVICE_ID_REQUIRED`, `DOWNLOAD_DISABLED`, `PROTECTED_CLIENT_REQUIRED`) strictly inline. **Search-Safe Guard:** Filtered `?search=` fetches NEVER overwrite Hive or invoke `purgeRemovedCourses`.
   - **Fail-Closed Course Attachment Viewing, Per-File Restrictions & `FLAG_SECURE` Policy:** `allowDeviceDownload` (`allowDownloads` wire field on `CourseSummary`/`CourseDetail`, Create & Edit Course) and per-file `CourseMaterial` restrictions (`isDownloadable`, `isScreenProtected` / `preventRecording`, edited via `MaterialRestrictionsSheet` -> `PATCH .../restrictions`) default to `false`. In-app viewing, media streaming, and `.gbenc` offline vault sync always request `?mode=view`, while explicit OS `Save to Device` (`?mode=download` via `SecureAttachmentService.downloadBytesForDeviceExport` + `FilePicker.saveFile`) is gated on `course.isInstructorOrCreator || material.isDownloadable` (no `open_filex`/`share_plus`). **Both `SecureAttachmentViewerScreen` and `MediaPlayerScreen`** (plus active `QuizTakeScreen` attempts and `LiveSessionRoomScreen` when `isStrictProtected && !isModerator`) enforce Android `WindowManager.LayoutParams.FLAG_SECURE` (and iOS `isScreenCaptured()` / `screenCaptureChanges` over `com.fcai.greyboard/window_security` & `com.fcai.greyboard/window_security_events`), ref-counted by `WindowSecurityService` (`MainActivity.kt` / `AppDelegate.swift`) and unconditionally released in `dispose()` and `SessionManager`. `SecureAttachmentService` checks `IOfflineVaultReader` before network and holds document payloads in a session-scoped bounded RAM LRU (`<= 20` / `<= 48 MB`). For online videos larger than `MediaLimits.onlineVideoRangeStreamThresholdBytes` (`25 MB`) without a cached preview or `.gbenc` vault entry, `SecureMediaPreviewService.prepareOnlineVideoStream` performs a `Range: bytes=0-0` JWT refresh probe and attaches `Authorization`, `X-Device-Id`, `X-Greyboard-Client`, `X-Greyboard-Device-Id`, and `X-Greyboard-Device-Name` headers to `MediaStreamTarget.headers` for `VideoPlayerController.networkUrl`, automatically falling back to `SecureMediaPreviewService.loadMediaFile` (`dio.download` `ResponseType.stream`, `<= 500 MB`, `.part` cleanup on cancel/error/revocation, 512-byte magic-byte gate) into scope-separated `greyboard_previews/<userId>/<courseId>/<scope>/` (`MediaPreviewScope.content`, `announcements`, vs. `classwork`, bounded disk LRU `750 MB` / `12` files).
   - **Mandatory Wipe-on-Logout & Session Revocation:** On explicit logout, Admin session revocation, or unrecoverable refresh failure, **delete all user-scoped Hive boxes (`profile_box`, `courses_box`, `archived_courses_box`, `course_details_box`, `announcements_box`, `announcement_comments_box`, `assignments_box`, `quizzes_box`, `live_sessions_box`, `course_content_box`, `course_people_box`, `course_attendance_box`, `course_calendar_box`, `course_grades_box`, `personal_calendar_box`, `notifications_box`, `pdf_reader_state_box`, `media_player_state_box`, `offline_vault_index_box`), per-user `StorageKeys.offlineVaultMasterKey(sanitizedUserId)` from `FlutterSecureStorage`, app-private cached preview/vault files, `greyboard_quiz_proctoring/` temp clips, and `greyboard_upload_stage/` temp uploads from disk** (do NOT preserve restricted course data on disk after logout).
   - **Encrypted `.gbenc` Offline Vault (Step 4B-2 + Wave 4 Classwork Sync):** Temporary material previews live in `getTemporaryDirectory()/greyboard_previews/<userId>/<courseId>/<scope>/` and persistent encrypted offline downloads live strictly inside `getApplicationSupportDirectory()/greyboard_vault/<userId>/<courseId>/<scope>/<itemId>.gbenc` (`announcements`, `classwork`, & `content` via `OfflineVaultTab`). Always enabled on Active and Archived courses regardless of `CourseDetail.allowDeviceDownload` (`allowDownloads`). Uses pure-Dart `cryptography: ^2.9.0` (`GbencFormat` + `GbencChunkCipher`: `1 MB` chunks executed via `Isolate.run`, `GBEN` v1 header, per-chunk `baseNonce XOR uint64(chunkIndex)`, UTF-8 AAD binding `userId|courseId|scope|itemId|chunkIndex|chunkSize|plaintextTotalBytes`, exact EOF + `plaintextTotalBytes` check, `1500 MB` soft warning / `2 GB` hard cap, and backwards-compatible `_schemaVersion = 1` `OfflineVaultCourseManifest.metadataCounts` for zero-attachment metadata tabs) with announcement detail hydration (`attachmentCount > 0 && attachments == null`), `OfflineVaultClassworkDiscovery` (`discoverClassworkTargets` hydrating `getAssignmentDetail` & student-only `getMySubmission` in bounded max-3 concurrent batches with non-fatal `404` tolerance, vaulting prompt `AssignmentAttachment`s only while skipping `SubmissionAttachment` binaries, syncing safe `getQuizzes` list metadata only — strictly zero `getQuizDetail`/answers/submissions/proctoring persisted — and `syncSafeCourseMetadata` for `CourseDetail`, `CourseCalendar`, and `CourseLiveSessions` list metadata only), incremental skip/prune sync, `ClassworkTabSliver` & `AnnouncementsTabSliver` enforcing `preventRecording` (`FLAG_SECURE`) on both `AttachmentViewerArgs` and `MediaPlayerArgs`, and calm offline browsing via `Failure.isPassiveConnectivityFailure` (`CourseAssignmentsRepositoryImpl._mapServerException` mapping `statusCode == null` transport errors to `NetworkFailure` in EN & AR). Both directories are deleted on unenroll, selective purge, or logout.

### 4.2 Canonical Feature Directory Structure

```text
lib/features/<feature_name>/
├── data/
│   ├── datasources/
│   │   ├── <feature>_local_data_source.dart      # Hive CE Box<String> CRUD + smart merge (Tier 2 only)
│   │   └── <feature>_remote_data_source.dart     # Dio REST calls + DioErrorParser
│   ├── models/
│   │   └── <feature>_model.dart                  # DTO: fromJson, fromLocalJson, toJson, toLocalJson, _schemaVersion
│   └── repositories/
│       └── <feature>_repository_impl.dart        # Traffic cop: 0ms cache, Rule 10, enrollment-diff purge, online writes
├── domain/
│   ├── entities/
│   │   └── <feature>.dart                        # Pure Dart entity (extends Equatable)
│   ├── repositories/
│   │   └── i_<feature>_repository.dart           # Either<Failure, T> + resetHydration() + broadcast streams
│   └── usecases/                                 # Single-responsibility callable classes (one call() method)
└── presentation/
    ├── bloc/                                     # <feature>_bloc.dart, _event.dart, _state.dart
    ├── screens/                                  # Lean orchestrator using FeatureSubScreenShell + AdaptiveLayoutManager
    ├── utils/                                    # <feature>_ui_helper.dart (status mappers, formatters)
    └── widgets/
        ├── <feature>_skeleton.dart               # Component-matched shimmer skeleton
        ├── <feature>_card.dart                   # Atomic item card
        ├── <feature>_editor_sheet.dart           # Modal bottom sheet using AppEditorSheet
        └── components/                           # Mandatory 3 responsive layout files
            ├── <feature>_mobile_layout.dart      # < 600px
            ├── <feature>_tablet_layout.dart      # 600px–1023px
            └── <feature>_desktop_layout.dart     # >= 1024px (landscape tablets, maxWidth: 1200)
```

### 4.3 Data, Domain & Presentation Layer Laws

- **Models (DTOs):**
  - Include `'_schemaVersion': 1` in `toLocalJson()` and strip it in `toJson()`.
  - Parse backend booleans defensively across `bool`, `int` (`0`/`1`), and `String` (`"true"`, `"false"`, `"1"`, `"0"`).
  - Parse UTC timestamps defensively: if a backend ISO string lacks `'Z'` or an offset (known quirk in Greyboard notifications/events), append `'Z'` before `DateTime.parse(...)` and convert to local time only in Presentation.
  - Transmit time-of-day strings in canonical 24-hour `HH:mm` / ISO-8601 UTC; format to 12-hour localized display strictly in Presentation.
  - Use `LocalizedFieldResolver.resolve(json, 'title', locale)` for any backend field that may gain Arabic columns (`titleAr` / `title_ar`) in the future.
- **Local Data Source (`Box<String>`):**
  - Collect keys to delete in `List<dynamic> keysToRemove` (Hive separates `int` and `String` key namespaces).
  - Always skip keys starting with `'__meta_'` when iterating records.
  - On remote list fetch, replace stale records missing from the authoritative server snapshot while preserving local-only UI metadata if needed.
- **Repositories:**
  - Always return `Right(List<Entity>.unmodifiable(models))` (Dart covariant list safety).
  - Pass `forceRefresh: false` on pagination `LoadMore` and empty search-clear resets.
- **Presentation:**
  - Use `_loadSeq` / `_searchEpoch` integer counters to discard stale async responses.
  - Carry `actionMessage` / `actionError` + `actionTimestamp` inside `Loaded` state so `BlocListener` -> `SnackBarUtils` shows toasts without blanking the screen.
  - Guard `BlocListener` navigation/toasts with `if (ModalRoute.of(context)?.isCurrent != true) return;`.
  - Wrap busy rows during online mutations in `AnimatedOpacity(opacity: isBusy ? 0.55 : 1.0)` + `IgnorePointer(ignoring: isBusy)`.

---

## Section 5: Networking, Authentication, Security & Multi-Scope Isolation

### 5.1 Dual-Dio `ApiClient` & Interceptor Chain (`lib/core/network/`)

1. **`dio` (Primary API Client):**
   `HttpsEnforcementInterceptor` -> `CorrelationIdInterceptor` (`X-Correlation-ID` UUID + `X-Device-Id`) -> `AdminApiLockInterceptor` (with `callFollowingErrorInterceptor: true`) -> `HttpLoggingInterceptor` -> `AuthInterceptor` -> `FailoverInterceptor` (Plug-in E).
2. **`refreshDio` (Auth-Free Refresh Client):**
   `HttpsEnforcementInterceptor` -> `CorrelationIdInterceptor` -> `HttpLoggingInterceptor`. Prevents recursive 401 refresh deadlocks.
3. **Secret-Redacted 1-Line Debug API Logging Law:** `HttpLoggingInterceptor` logs strictly in `kDebugMode` via `debugPrintSynchronously` in 1-line `[API] METHOD /path -> STATUS (duration)` format prefixed with `✅` (`2xx`), `↪️` (`3xx`), or `❌` (`4xx`/`5xx`/transport error), plus `[API]   ↳ Reason: <sanitized message> | Fields: [...]` on non-`2xx`/errors, redacting sensitive query params/tokens (`code`, `token`, `refreshToken`, `password`, `secret`, `key`, Bearer JWTs) and **NEVER** printing request bodies, response bodies, `attemptedValue`, or `Authorization` headers.

### 5.2 Client-Side Admin API Lock (`AdminApiLockInterceptor`)

Mirroring the web frontend's `authInterceptor`, when the authenticated user's `role == 'Admin'` (matched case-insensitively across `String` and `List` JWT role claims via `JwtClaimsDecoder` on `RbacGuard.normalizePath`), block all outgoing HTTP requests **EXCEPT**:
- `/api/admin` or `/api/admin/...`
- `/health`, `/api/auth/...`
- `/api/user/profile`, `/api/user/profile/picture`, `/api/user/change-password`, `/api/user/change-email`, `/api/user/complete-profile`, `/api/user/confirm-email-change`
Any other request from an `Admin` session MUST be rejected immediately with a synthetic `403 Forbidden` `DioException` (forwarding to `HttpLoggingInterceptor` via `callFollowingErrorInterceptor: true`).

### 5.3 Token Storage, `AuthInterceptor` & Live DB Session Revocation

- Store `accessToken`, `refreshToken`, `expiresAt`, `userId`, `userFullName`, `email`, and `role` in `FlutterSecureStorage` (`AndroidOptions(resetOnError: true)`, `IOSOptions(accessibility: KeychainAccessibility.first_unlock)`).
- **Single-Flight Refresh:** Concurrent `401`s await one shared `_refreshFuture` calling `POST /api/auth/refresh-token` with `{ refreshToken }`, rotating both access and refresh tokens.
- **Guards:**
  - Monotonic `AuthEventBus.sessionEpoch` guard (stale refresh failures from a prior session never wipe a new session).
  - Stale-token guard (if another request already rotated the token, retry immediately).
  - `FormData.clone()` before retrying `401` on multipart uploads.
  - Public endpoints (`/api/auth/login`, `/api/auth/login/external`, `/api/auth/register`, `/api/auth/confirm-email`, `/api/auth/resend-confirmation-email`, `/api/auth/forgot-password`, `/api/auth/reset-password`, `/api/user/confirm-email-change`, `/health`) strip `Authorization`.
  - Business `401`s (e.g. wrong current password on `/api/user/change-password` when body carries a business password message) pass through without logging out, never bypassing `hardExpired` session revocation.
  - Because `FCAI.Greyboard.API` validates `UserSessions` & `LockoutEnd` in SQL Server on every request, a failed refresh with `401`/`403` or structured revocation error (`TOKEN_REVOKED`, `TOKEN_EXPIRED`, `INVALID_TOKEN`, `USER_INACTIVE`, `ACCOUNT_LOCKED`, `AUTH_SESSION_COMPROMISED`) triggers `SessionManager.logoutAndWipe()` -> wipes all user Hive boxes & preview files -> redirects to `/login`. Transient `5xx` or offline errors NEVER log the user out.

### 5.4 `SessionManager` Lifecycle (Disk-First + Wipe-on-Logout)

- **`switchUserSession(newUserId)`:**
  1. Pause `AutoRefreshController`.
  2. Cancel scheduled local notifications (`notificationService.cancelAll()`) and clear `WindowSecurityService.clearAll()`.
  3. Close previous user's Hive boxes and open `newUserId`'s encrypted boxes (`storageService.switchUser(newUserId)`).
  4. Reset all registered Rule 10 hydration sets (`registerHydrationReset`).
  5. Sync `widget_is_authenticated: true` to OS Home Widget storage.
- **`logoutAndWipe()`:**
  1. **Pre-Wipe Hook (`onBeforeRemoteLogout`) & Remote Logout:** Invoke `SessionManager.onBeforeRemoteLogout` **before** `onRemoteLogout` and **before** `tokenStorage.clearTokens()` so `FcmPushCoordinator.unregisterCurrentToken()` sends `POST /api/notifications/device-tokens/unregister` (`skipAuthRefresh: true`, `4s` timeout, clearing `fcm_registered_token_meta`) while the Bearer JWT is still valid, followed by best-effort `POST /api/auth/logout` with `{ refreshToken }`.
  2. Set `widget_is_authenticated: false` and clear OS Home Widget data.
  3. Cancel all local notifications, clear `WindowSecurityService.clearAll()`, and pause `AutoRefreshController`.
  4. **Delete from disk** all Hive boxes belonging to `activeUserId` (`profile_box`, `courses_box`, `archived_courses_box`, `course_details_box`, `announcements_box`, `announcement_comments_box`, `assignments_box`, `quizzes_box`, `live_sessions_box`, `course_content_box`, `course_people_box`, `course_attendance_box`, `course_calendar_box`, `course_grades_box`, `personal_calendar_box`, `notifications_box`, `pdf_reader_state_box`, `media_player_state_box`, `offline_vault_index_box`), delete `StorageKeys.offlineVaultMasterKey(sanitizedUserId)` from `FlutterSecureStorage`, clear `SecureAttachmentService` RAM cache & `SecureMediaPreviewService` active transfers, and delete `getTemporaryDirectory()/greyboard_previews/<userId>/`, `getTemporaryDirectory()/greyboard_quiz_proctoring/`, `getTemporaryDirectory()/greyboard_upload_stage/`, plus `getApplicationSupportDirectory()/greyboard_vault/<userId>/`.
  5. Clear `ITokenStorage` and reset all Rule 10 hydration sets (preserving persistent `StorageService.getDeviceId()` in global `appPrefsBox` across logout/login so single-device bindings never drift).
- **Persistent Device Identity & Live Media Channels (`DeviceContextService`, `LiveMediaPermissionsService`):** Resolves `deviceId` from `StorageService.getDeviceId()`, `clientPlatform` (`FlutterAndroid` / `FlutteriOS`), and native device name via `com.fcai.greyboard/device_info` `MethodChannel` in `MainActivity.kt` (`Build.MANUFACTURER` + `Build.MODEL`) & `AppDelegate.swift` (`UIDevice.current.name`, strictly sanitized to printable ASCII `0x20..0x7E`, capped at `256` chars). `CorrelationIdInterceptor` / `ApiClient` attach `X-Greyboard-Client`, `X-Greyboard-Device-Id`, and `X-Greyboard-Device-Name` on both `dio` and `refreshDio`. `LiveMediaPermissionsService` wraps `com.fcai.greyboard/media_permissions` (`MainActivity.kt` isolated `requestCode == 9401` chaining non-9401 codes to `super.onRequestPermissionsResult` + `AppDelegate.swift` `AVCaptureDevice` `.video`/`.audio`), while `WindowSecurityService` exposes iOS `isScreenCaptured()` and `screenCaptureChanges` (`com.fcai.greyboard/window_security` & `com.fcai.greyboard/window_security_events`).

### 5.5 Environment, Secrets & Native Security

- **Config Precedence & `.env` Debug Bundling:** `--dart-define` (`API_BASE_URL`, `REMOTE_MANIFEST_URL`, `GOOGLE_SERVER_CLIENT_ID`, `MICROSOFT_CLIENT_ID`, `MICROSOFT_TENANT_ID`) -> `!kReleaseMode` `.env` (`pubspec.yaml` `assets: - .env`, strictly gitignored, preserved in Android `flutter_assets` via `androidResources.ignoreAssetsPattern` in `android/app/build.gradle.kts` excluding `:.*:`) -> `!kReleaseMode` platform fallback (`http://10.0.2.2:5112` on Android / `http://localhost:5112` on desktop/iOS) -> `kReleaseMode` production fallback (`ApiConstants.defaultProductionBaseUrl = 'https://greyboard.runasp.net'`). `RemoteEndpointService` rejects cached local URLs from `_persistedProductionBaseUrl` and skips local health probing whenever an explicit non-local `API_BASE_URL` is configured without `LOCAL_API_BASE_URL`.
- **Android Network Security:** Release enforces HTTPS-only (`cleartextTrafficPermitted="false"`); Debug allows cleartext strictly for `localhost`, `127.0.0.1`, and `10.0.2.2`.
- **Android Hardening & Native Camera/Mic Policy:** `android:allowBackup="false"`, R8 `isMinifyEnabled = true`, `isShrinkResources = true`, `-keep class com.fcai.greyboard.** { *; }`, plus R8 keep rules for `mobile_scanner` / ML Kit / Barhopper / CameraX (`dev.steenbakker.mobile_scanner.**`, `com.google.mlkit.**`, `com.google.android.libraries.barhopper.**`, `androidx.camera.**`, `io.flutter.plugins.camerax.**` for `camera: ^0.12.2` / `camera_android_camerax` w/ `enableAudio: false`) in `android/app/proguard-rules.pro`. `AndroidManifest.xml` declares `CAMERA`, `RECORD_AUDIO`, `MODIFY_AUDIO_SETTINGS`, and optional `<uses-feature android:name="android.hardware.camera"|"android.hardware.microphone" android:required="false" />` (`ios/Runner/Info.plist` declares `NSCameraUsageDescription` & `NSMicrophoneUsageDescription`) for Live Sessions (`webview_flutter`), while Quiz Proctoring stays strictly video-only (`CameraController(..., enableAudio: false)`).

---

## Section 6: Backend API Contract, Quirks & Error Parsing (`FCAI.Greyboard.API`)

### 6.1 Envelopes & Dual Validation Error Format

- **Standard Envelope (`ApiResponse<T>`):** `{ statusCode, success, message, timestamp, traceId, data }`
- **Paginated Envelope (`PaginatedResult<T>`):** `{ items, pageIndex, pageSize, totalCount, totalPages, hasPreviousPage, hasNextPage }`
- **Dual Error Parsing (CRITICAL):**
  - Service `ValidationException` returns `errors` as a **List**: `[{ "field": "Email", "message": "...", "attemptedValue": "..." }]`.
  - MVC / FluentValidation auto-validation returns `ValidationProblemDetails` where `errors` is a **Map**: `{ "Email": ["msg1", "msg2"] }`.
  - `DioErrorParser` MUST parse both shapes into `Map<String, List<String>> fieldErrors` so forms can bind inline errors directly to fields, and MUST strip `stackTrace`/`details`/`innerException`/`exception`.
  - Suppress global error toasts for `401`, `403`, `404`, and `422` containing `'student id'` (handled inline by Join Course / forms).

### 6.2 Route Prefix Quirk & Exact Multipart Field Names

- **Route Prefix Quirk:**
  - Singular `api/course/...`: Courses, Modules, Content, Announcements, Comments, People/Enrollments, Course Calendar, Assignments, Submissions, Plagiarism, Grades, Attendance.
  - **Plural `api/courses/{courseId:guid}/...`**: **Quizzes** (`QuizController`), **Violation Captures** (`ViolationCaptureController`), and **Live Sessions** (`LiveSessionController`).
- **Exact Multipart `FormData` Field Names:**
  - Profile Picture (`POST /api/user/profile/picture`): `file` (`<= 5 MB`)
  - Course Create/Update (`POST/PUT /api/course`): `coverImage` (`<= 5 MB`) + form fields
  - Module Content (`POST /api/course/{id}/content`): `file` (`Docs <= 30 MB`, `Img/Audio <= 10 MB`, `Video <= 500 MB`)
  - Announcements (`POST/PUT /api/course/{id}/announcements`): `attachments` (create) | `newAttachments` + `RemoveAttachmentIds` (update)
  - Assignments (`POST/PUT /api/course/{id}/assignments`): `attachments` (create) | `newAttachments` + `RemoveAttachmentIds` (update)
  - Assignment Submission (`POST /api/course/{id}/assignments/{aid}/submissions`): `files` (list, `>= 1` required)
  - Quiz Create/Update (`POST/PUT /api/courses/{id}/quizzes`): `Questions[i]...` + question image keyed by `"{orderIndex}"` (`<= 20 MB`)
  - Quiz Submit (`POST /api/courses/{id}/quizzes/{qid}/submit`): `request.Answers[i]...` + `video` (optional `IFormFile`, `<= 500 MB`)
  - External Gradebook Import (`POST /api/course/{id}/gradebook/external-grades`): `file` (`.xlsx`)
- **Authenticated Violation Captures:** Never treat violation capture filenames as `/uploads/...` URLs; always fetch with Bearer auth via `GET /api/courses/{courseId}/quizzes/{quizId}/violation-captures/{fileName}` using `ResponseType.bytes`.

### 6.3 Canonical Password & Validation Rules

- **Password Policy (Enforce Backend Identity Rule Everywhere):** `>= 8` chars, at least 1 uppercase, 1 lowercase, 1 digit, and 1 non-alphanumeric character.
- **Backend Auth & Refresh Quirks Verified (`FCAI.Greyboard.API`):**
  - `.NET` `ExceptionHandlerMiddleware` returns structured Production error envelopes on `401`/`403`/`404` (`TOKEN_REVOKED`, `TOKEN_EXPIRED`, `INVALID_TOKEN`, `USER_INACTIVE`, `ACCOUNT_LOCKED`, `AUTH_SESSION_COMPROMISED`) vs. expanded ProblemDetails/Exception messages in Development; `AuthInterceptor` classifies all `401`/`403` and explicit revocation codes on `/api/auth/refresh-token` as hard logout (`logoutAndWipe()`), while keeping `5xx`/network offline non-destructive.
  - `POST /api/auth/logout` passes `extra: {'skipAuthRefresh': true}` with a short timeout and advances `AuthEventBus.advanceSessionEpoch()` before wipe.
  - `"Invalid username or password."` is mapped cleanly to localized EN/AR credentials error copy via `DioErrorParser`.
  - Unverified account login (`400`, `EmailNotConfirmed`) is detected in the Data layer and mapped to `EmailNotConfirmedFailure` / `EmailNotConfirmedException` so `AuthBloc` carries the identifier into `/confirm-email` (`0s` initial cooldown).
  - **Dual-Mode OTP & Resend Confirmation (`f4e1928`):** `POST /api/auth/confirm-email` and `POST /api/auth/reset-password` accept either a GUID link code or a 6-digit numeric OTP (requiring `email` or `usernameOrEmail` for 6-digit OTPs; 15m OTP TTL, 5-attempt lockout mapped to `OtpAttemptsExceededException` / `OtpAttemptsExceededFailure`). `POST /api/auth/resend-confirmation-email` (`ApiConstants.resendConfirmationEmail`, public) enforces a 60s cooldown and returns HTTP `429` + `Retry-After` header parsed by `DioErrorParser.extractRetryAfterSeconds` -> `RateLimitException` / `RateLimitFailure(retryAfterSeconds)`. `ConfirmEmailMode.emailChange` (`POST /api/user/confirm-email-change`) remains strictly **GUID-only**. In local dev, `DevEmailLoggingDecorator` logs `[DEV-OTP]` with both `Code=<6-digit>` and `Link=<guid-url>`.
  - **In-Place OTP UX Law:** Clipboard paste (`pasteExtractor` -> `AuthCodeExtractor.extractSixDigitOtp`) and manual 6th-digit typing fill all 6 `SegmentedOtpInput` boxes visibly without auto-submitting; manual verification keeps `SegmentedOtpInput` visible (`enabled: !isSubmitting`) with in-place loading on `AppActionButton` (full-screen verifying view reserved strictly for automatic `?code=<guid>` deep links).
- **SSO (`POST /api/auth/login/external`):**
  - `provider: 1` (Microsoft) or `provider: 2` (Google).
  - **MUST** send the **OIDC ID Token JWT** (never an OAuth access token).
  - If response has `isNewUser == true`, route immediately to `/complete-profile`.
- **Notifications & System Announcements + FCM Closed-App Push (`Wave A1` + `Wave 2` Verified):**
  - `GET /api/admin/announcements/active` sits behind `AdminController`'s class-level `[Authorize(Roles = "Admin")]` (returning `403` for normal users), so mobile does not poll `/api/admin/announcements/active`; instead, System Announcements are delivered directly inside `GET /api/notifications/{top}` via `NotificationType.SystemAnnouncement` (`12`) inside the full-screen `/notifications` inbox.
  - Added bulk `PATCH /api/notifications/read-all` (`NotificationsRepositoryImpl.markAllAsRead` gracefully falls back to individual `markAsRead(id)` calls on cached unread IDs when `/read-all` returns `404`), fixed `AcceptEnrollmentsBulkAsync` notification dispatch in `EnrollmentService`, and added 4 zero-migration `NotificationType` (`HasConversion<int>()`) triggers: `NewAnnouncementComment = 13` (actor-excluded in `AnnouncementService.AddCommentAsync`), `QuizLaunched = 14` (`QuizLifecycleService` deduped transitions), `NewCalendarEvent = 15` (`CourseCalendarService.CreateEventAsync`), and `GradeUpdated = 16` (`GradeService.AssignGradeByStudentAsync` only when `IsPublished == true`).
  - **FCM Closed-App Push & Monochrome Styling (`FcmPushCoordinator` — `DONE`):** `firebase_core: ^5.2.0` + `firebase_messaging: ^17.1.0` targeting Firebase project `greyboard-8b2ad`. Android `applicationId` & iOS `PRODUCT_BUNDLE_IDENTIFIER` migrated to `com.fcai.cu.greyboard` while keeping Android `namespace = "com.fcai.greyboard"`, `MainActivity.kt` Kotlin package, and Microsoft OAuth scheme `com.fcai.greyboard://auth` untouched. Client configs `android/app/google-services.json` & `ios/Runner/GoogleService-Info.plist` stay gitignored with conditional `com.google.gms.google-services` (`4.4.4`) application in `android/app/build.gradle.kts`. Android creates high-importance channel `greyboard_notifications` (`com.google.firebase.messaging.default_notification_channel_id`) alongside `greyboard_high_importance_channel`, applies `<color name="notification_accent">#E4E4E7</color>` (`values/colors.xml`) / `#111111` (`values-night/colors.xml`) via `com.google.firebase.messaging.default_notification_color`, and renders foreground/scheduled local alerts via `NotificationService` resolving `Color(0xFFE4E4E7)` for Light and `Color(0xFF111111)` for Dark/OLED from `StorageService` + `BigTextStyleInformation`. `FcmPushService` shares an in-flight `_initFuture` (bounded to `1500ms` before `runApp`, awaited cleanly by `syncTokenForSession`) and uses `FirebaseMessaging.instance.getToken()` + `onTokenRefresh` (avoiding `register()`/`onRegistered` FID timeouts). `FcmPushCoordinator` prompts once for Android 13+ notification permission (`POST_NOTIFICATIONS`) for non-Admin sessions, registers/rotates tokens via `POST /api/notifications/device-tokens` (`{ token, platform, deviceId }`), unregisters pre-wipe via `POST /api/notifications/device-tokens/unregister` (`SessionManager.onBeforeRemoteLogout`), refreshes `NotificationsRefreshBus` + shows foreground local alerts with `LocalNotificationTapPayload.notificationGuid`, routes background/terminated/local taps via pure-core `NotificationRouteResolver` (`1500ms` dedup + best-effort `PATCH /api/notifications/{id}/read`), and skips Admin sessions completely.
- **Backend Courses & Enrollment Quirks Verified (Features 3A & 3B-1 + Wave 1 & Wave 3A Sync):**
  - `CourseListItemResponse.cs` omits `idGenType` (`null` on `GET /api/course/public`); the Data layer detects `422 StudentIdRequired` -> `StudentIdRequiredFailure`, `422 StudentIdTaken` -> `ValidationFailure(fieldErrors: {'studentIdInCourse': [...]})`, and `422 DeviceIdRequired` -> `DEVICE_ID_REQUIRED` (`JoinCourseRequest` includes `deviceId`, `deviceName`, `devicePlatform`).
  - `GetCourseResponse` (`GET /api/course/{id}`) omits `isArchived`/`status` (resolved from `isArchivedHint` + `archived_courses_box`) and `idGenType` (preserved via local cache because `PUT /api/course/{id}` overwrites `course.IdGenType` unconditionally).
  - **Creator Archive / Unarchive, `allowDownloads` & `restrictToSingleDevice` Sync:** `POST /api/course/{id}/archive` & `POST /api/course/{id}/unarchive` transition course archive state for the `Creator` only (`0ms` Hive box move `courses_box` <-> `archived_courses_box` via `CourseLocalDataSource.moveCourseArchiveState`; `403 CREATOR_ONLY` stays inline; `422 CourseAlreadyArchived` / `CourseAlreadyActive` self-heal local box placement). `allowDownloads` (`allowDeviceDownload` in domain entities) and `restrictToSingleDevice` (`RestrictToSingleDevice` form field) sync across `CourseSummary`, `CourseDetail`, Create Course, Edit Course (`CourseFormStep2Fields`), and `CourseInfoSheet`, while keeping `.gbenc` offline vault always enabled. Guarded HTTP `206` online video range streaming (`> 25 MB` threshold in `MediaLimits.onlineVideoRangeStreamThresholdBytes`, `Range: bytes=0-0` JWT refresh probe with `X-Greyboard-*` headers, automatic fallback to `SecureMediaPreviewService.loadMediaFile`) streams large uncached course videos cleanly.
  - `CreateCourseRequestValidator` & `UpdateCourseRequestValidator` enforce `MaxStudents > 0` whenever non-null and validate `CoverImageUrl` with `.MaximumLength(500)` only (accepting relative `/uploads/...` paths); `PUT /api/course/{id}` implements 4-branch cover preservation (new file multipart `coverImage`, new URL, explicit removal `CoverImageUrl=""`, or keep existing path).
  - Genuine course-access `403`, `404`, and `400 CourseDeleted` on course workspace endpoints map to `CourseAccessRevokedException` / `CourseAccessRevokedFailure`, triggering `CourseCacheSecurityPurger` + auto-exit, while `CourseForbiddenClassifier` keeps `DEVICE_LOCKED`, `DEVICE_ID_REQUIRED`, `DOWNLOAD_DISABLED`, and `PROTECTED_CLIENT_REQUIRED` strictly inline without purging caches.
  - Default course covers use folder/file paths containing spaces (`/uploads/courses/Default Covers/Default Image{1..4}.png`) handled via safe path-segment encoding in `MediaUrlResolver`.
  - `DELETE /api/course/{id}` accepts `DeleteCourseOptionsRequest` query params (`deleteCourse`, `deleteAnnouncements`, `deleteClasswork`, `deleteContent`, `deletePeople`, `deleteCalendar`, `deleteGrades`, `deleteAttendance`) and returns `{ courseDeleted: bool }`. `POST /api/course/{id}/leave` allows `Student` and `Instructor` (even archived) to unenroll (`403` for `Creator`).
- **Backend Announcements, Comments & Attachments Quirks Verified (Feature 3B-2):**
  - Multipart field names differ by verb: `POST /api/course/{courseId}/announcements` expects `attachments` (`List<IFormFile>?`), whereas `PUT /api/course/{courseId}/announcements/{announcementId}` expects `newAttachments` (`List<IFormFile>?`) plus repeated `RemoveAttachmentIds` (`List<Guid>?`) entries.
  - `AnnouncementListItemResponse` (`GET /api/course/{courseId}/announcements`) omits `courseId` and `attachments` (returning only `attachmentCount` and `commentCount`), so the client lazily fetches `GET .../announcements/{announcementId}` on card expand and before opening edit mode on collapsed cards with attachments.
  - No dedicated announcement pin endpoint exists; pin/unpin uses `PUT .../announcements/{announcementId}` preserving `Title`, `Content`, `AllowComments` and omitting `RemoveAttachmentIds` so existing attachments stay intact (backend sets `IsEdited = true`).
  - `GET .../announcements/{announcementId}/attachments/{attachmentId}/download` streams raw auth-gated bytes (`FileContentResult`), constrained client/server-side to `50 MB` (`MediaLimits.maxGeneralFileBytes`, max `10` new files / `100 MB` per batch). Comment `403` on own-comment edit/delete stays inline without revoking course access (`CourseAccessRevokedException` applies only to course/announcement read/mutation `403`/`404`).
- **Backend Course Content Quirks Verified (Feature 4A + Wave 3A Restrictions):**
  - `MaterialModuleController` (`api/course/{courseId}/modules`) and `CourseMaterialController` (`api/course/{courseId}/modules/{moduleId}/content`): always read via `GET /modules/with-content` (filters `!m.IsDeleted` on both modules and materials; `GET /modules` currently omits `!m.IsDeleted`).
  - Single-file material upload uses `[FromForm]` field name **`file`** plus `isDownloadable` & `isScreenProtected` form fields (`MaterialUploadSheet` pre-fills `isDownloadable` from `course.allowDeviceDownload`); HTTP `413` maps to `MediaInputErrorCode.fileTooLarge`.
  - **Per-File Restrictions (`PATCH .../content/{materialId}/restrictions`) & Viewing Modes:** Instructors/Creators (`!course.isArchived`) edit `isDownloadable` & `isScreenProtected` via `MaterialRestrictionsSheet` (`0ms` in-place `course_content_box` patch). In-app viewing, streaming, and `.gbenc` vault sync append `?mode=view`, while explicit OS `Save to Device` uses `?mode=download` (gated on `course.isInstructorOrCreator || material.isDownloadable`). Note backend `LocalFileStorageService` reads `FileInfo.Length` before `fileStream` flushes, so payloads `< 4 KB` may report `fileSize: 0`.
- **Backend Course People & Enrollments Quirks Verified (Feature 3B-3 + Wave 3A Device Reset):**
  - All 6 endpoints live on `CourseController.cs`: `GET /api/course/{courseId}/enrollments` (`{ instructors, students, numberOfStudents }`), `GET /api/course/{courseId}/waiting-list` (`{ pendingRequests }`), `POST /api/course/{courseId}/enrollments/respond`, `POST /api/course/{courseId}/enrollments/respond-bulk`, `POST /api/course/{courseId}/enrollments/manage`, and `POST /api/course/{courseId}/enrollments/{studentUserId}/reset-device`.
  - Wire key for user avatar is `profilePicUrl`; `GET /enrollments` returns `boundDeviceName`, `boundDevicePlatform`, `deviceBoundAt`, and `hasBoundDevice` (shown to Instructors/Creators in `PeopleMemberCard`, alongside `"Reset Device"` via `AppDialog.confirm` patching `course_people_box` at `0ms` when `!course.isArchived`) and excludes the `Creator` (never listed in `instructors` or `students`); `GET /waiting-list` throws `422 WaitlistDisabled` when `!allowWaitlist` (mapped cleanly to `[]`).
  - `Remove` decrements `numberOfStudentsEnrolled` only when the removed member is a `Student` (removing an `Instructor` leaves `numberOfStudentsEnrolled` unchanged); `AssignInstructor` (`Student -> Instructor`) decrements `numberOfStudentsEnrolled` by `1` in-place. No Demote (`Instructor -> Student`), manual Invite/Add User, or Edit-Student-ID endpoints exist yet.
  - Keep course-level `403`/`404`/`CourseDeleted` (`CourseAccessRevokedException` -> purge + exit) strictly separate from inline `Creator`-only `403` (`CREATOR_ONLY_ACTION`) and stale/invalid target-enrollment `404`/`422` (`ENROLLMENT_NOT_FOUND`, `ENROLLMENT_DELETED`, `ENROLLMENT_NOT_PENDING`, `COURSE_FULL`, `ALREADY_INSTRUCTOR`).
- **Backend Course Attendance & Gradebook Quirks Verified (Feature 3B-4):**
  - `AttendanceController` (`api/course/{courseId}/attendance`) enforces Instructor/Creator access on `GET /attendance` (`403` for Students); mobile derives Student published attendance history from `GET /api/course/{courseId}/gradebook`, filtered strictly inside `CourseAttendanceRemoteDataSource` to `type == 'Attendance'` AND `studentUserId == currentUserId`.
  - **Option A Backend Enhancement Applied (`services/api` + `apps/web` parity):** `AttendanceListResponse.IsPublished` is projected from linked active `!gi.IsDeleted` `GradeItem` (`AttendanceRepository.GetAllAttendancesWithScansAsync`), and `GradeService.PublishGradesAsync` throws `422 BusinessRuleException("AlreadyPublished", ...)` prior to saving or dispatching duplicate `NotificationType.GradePublished` notifications (mobile maps `AlreadyPublished` -> `ALREADY_PUBLISHED` and self-heals `isPublished: true` in `course_attendance_box`).
  - **Revocation vs. Inline Error Distinction:** `403`/`404` on `GET /attendance` or `GET /gradebook` (and `CourseDeleted` on any call) triggers `CourseAccessRevokedException`; `404`/`422` on `POST .../students` (`STUDENT_NOT_FOUND`), `DELETE .../attendance/{id}` / `DELETE .../scans/{scanId}`, and `POST .../scan` (`INVALID_QR_CODE`, `QR_CODE_EXPIRED`, `QR_CODE_CAPACITY_REACHED`, `ALREADY_SCANNED`) remain strictly inline without purging or exiting the course.
- **Backend Course Calendar Quirks Verified (Feature 3 — Course Calendar Step A):**
  - `CourseCalendarController` (`api/course/{courseId}/calendar`) returns string `eventType` (`Lecture`, `Lab`, `Exam`, `Meeting`, `Assignment`, `Quiz`, `Other`) and `source` (`Manual`, `AutoQuiz`, `AutoAssignment`) on responses, whereas `POST`/`PUT` requests expect integer `eventType` (`0..6` = `Lecture`..`Other`) and UTC ISO-8601 timestamps. Unfiltered `GET /api/course/{courseId}/calendar` fetches all visible events so tab pill counts stay exact and local day grouping stays timezone-safe.
  - Auto-synced quiz/assignment events (`AutoQuiz`, `AutoAssignment`) are read-only (`CannotEditAutoEvent` / `CannotDeleteAutoEvent` `422` stays inline alongside `EventDeleted` / single-event `404`); `AutoAssignment` due items return zero-duration `StartDateTime == EndDateTime` (rendered as a single isolated timestamp via `CalendarGridHelper.formatTimeRange`).
  - Weekly recurrence (`isRecurring` + `recurrenceEndDate`) supports per-occurrence or series mutations: `PUT` with `updateAllInGroup: true` updates metadata/type across future items (`>= UtcNow`) while preserving each occurrence's timestamps (UI disables date/time pickers with a note), and `DELETE` with `deleteAll: true` deletes the entire `recurrenceGroupId` series.
  - **Backend `CreatedByUserName` Quirk on `POST`/`PUT`:** `CreateEventAsync` & `UpdateEventAsync` return `MapToResponse(..., userId.ToString())` (exposing raw creator GUID in `CreatedByUserName`, whereas `GET` returns `e.CreatedBy`). `CourseCalendarUiHelper.resolveCreatedByMeta` compares against `currentUserId`/`currentUserFullName` -> `calendarCreatedByYou` (`"Added by you"`) and suppresses any unrecognized UUID via `CalendarGridHelper.isUuid`.
  - Course `403`/`404` on `GET /calendar` and `CourseDeleted` trigger `CourseAccessRevokedException` -> `purgeCourseCalendar` + exit; single-event `404` (`!msgLower.contains('course')`) stays inline.
- **Backend Global & Personal Calendar Quirks Verified (Feature 2 — Global Calendar Step B):**
  - `UserCalendarController` (`api/calendar`): `GET /api/calendar` returns combined personal + enrolled-course events (`AggregatedCalendarEventResponse`), `POST /api/calendar/events` returns `List<UserCalendarEventResponse>`, `PUT /api/calendar/events/{id}` returns single `UserCalendarEventResponse`, and `DELETE /api/calendar/events/{id}?deleteAll=` removes single or recurring series.
  - `UserCalendarEventResponse` omits `eventSource`; client repository defaults personal mutation responses to `CalendarEventSource.personal`. Server defaults omitted colors to `#3498DB`, paired with 8 web preset color swatches (`#3b82f6`..`#84cc16`).
  - `PUT` with `updateAllInGroup: true` updates `title`/`description`/`color` on future series items (`>= DateTime.UtcNow`) while preserving each occurrence's timestamps; `404` (`EVENT_NOT_FOUND`) and `422 EventDeleted` (`EVENT_DELETED`) remain inline.
- **Backend Course Classwork Part A (Assignments, Submissions, Grading & Plagiarism + Wave 2 Enhancements):**
  - `AssignmentController` & `GradeController` use singular `api/course/{courseId}/...` routes (whereas future Quizzes in Part B use plural `api/courses/{courseId}/quizzes`). Exact multipart fields: `attachments` on `POST /assignments`, `newAttachments` + repeated `RemoveAttachmentIds` on `PUT /assignments/{id}`, and `files` (`>= 1` required) on `POST /assignments/{id}/submissions`. `DueDate > DateTime.UtcNow` is enforced on both Create and Update.
  - Keep `403 INSTRUCTOR_ONLY` (`"Only instructors..."` on instructor submission/grading routes) cleanly separate from `CourseAccessRevokedException`; keep item-level `404`/`422` codes inline (`ASSIGNMENT_DELETED`, `DUPLICATE_SUBMISSION`, `SUBMISSION_CLOSED`, `LATE_PERIOD_EXPIRED`, `SUBMISSION_GRADED`, `DELETION_NOT_ALLOWED`, `DEADLINE_NOT_PASSED`, `SCORE_EXCEEDS_TOTAL_POINTS`, `ALREADY_PUBLISHED`, `GRADE_ITEM_NOT_FOUND`, and `404` -> `PLAGIARISM_REPORT_NOT_READY`).
  - **Wave 2 Backend Updates:** `GradeService.AssignSubmissionGradeAsync` unlocks pre-deadline grading (`AssignmentService.GetStudentSubmissionAsync` still hides grades until `gradeItem.IsPublished == true`, and `DeleteSubmissionAsync` blocks deleting graded submissions via `SubmissionGraded`), while `PublishGradesAsync` still enforces `DeadlineNotPassed` before `DueDate`. Server-truth `bool IsPublished` is projected from active `!gi.IsDeleted && gi.IsPublished` `GradeItem` records on `AssignmentListItemResponse`, `AssignmentDetailResponse`, `QuizListItemResponse`, and `QuizDetailResponse` with zero extra queries (`publishGrades` `200 OK` or `422 AlreadyPublished` also patches `assignments_box` in place).
- **Backend Course Classwork Part B (Quizzes, Timed Runner, Grading, Proctoring & Ended-Quiz Reactivation):**
  - **Route Prefix Split:** Plural `/api/courses/{courseId}/quizzes...` & `/api/courses/{courseId}/quizzes/{quizId}/violation-captures...` vs. singular `/api/course/{courseId}/quiz/{quizId}/submissions/{submissionId}/answers/{answerId}/grade` (per-answer written grade `0 <= score <= question.points`) and `/api/course/{courseId}/grades/quiz/{quizId}/submissions/{submissionId}/grade` (overall override `0 <= score <= totalPoints`) & `POST /api/course/{courseId}/grades/quiz/{quizId}/publish` (no pre-deadline publish lock on quizzes; `200 OK` or `422 AlreadyPublished` self-heals `quizzes_box`).
  - **Lifecycle & Reactivation:** `Quiz.GraceMinutes = 1` (`public const int`) and `QuizLifecycleService` `10s` polling (`TimeSpan.FromSeconds(10)`). `Quiz.RecalculateStatus(DateTime utcNow)` transitions edited quizzes cleanly to `Pending`, `Launched`, or `Ended` (`<= DeadlineWithGrace`), while `UpdateQuizAsync` blocks `QuizAlreadyPublished` (`gradeItem.IsPublished == true`), skips `HardDeleteExistingQuestionsAndOptions` when `hasSubmissions == true` (throwing `QuizHasSubmissions` on structural/points/cheat-detection edits while allowing schedule/metadata reactivation), and runs `ValidateCheatDetectionChange` against `newEndDateTime`.
  - **Submission & Status/Report Guards:** `SubmitQuizRequestValidator` requires non-empty answered items (`RuleFor(x => x.Answers).NotEmpty()`), so unanswered entries are filtered on Mobile & Web and `0`-answer timeouts skip `POST` cleanly. Map `403` `"not available yet"` -> `QUIZ_NOT_AVAILABLE` separately from `"accepted member"` -> `CourseAccessRevokedException`, `403 INSTRUCTOR_ONLY` inline on instructor grading routes, and `404` on `/cheating-report` (excluding `'report'`/`'capture'`/`'answer'` from course-not-found) -> `CHEATING_REPORT_NOT_READY` without caching `404`s.
  - Web quiz runner auto-submits on timer expiration and records video-only proctoring (`640×360 @ 15fps`, `350 kbps`, `audio: false`) with a 2s `MediaRecorder.onstop` upload fallback; both Mobile & Web present explicit Anti-Cheat confirmation on creation/enable and a single pre-start video-only consent gate.
- **Backend Course Grades (Gradebook) Quirks Verified (`GradeController`):**
  - Singular `/api/course/{courseId}/gradebook` endpoints: `GET /gradebook` returns `publishedOnly: true` items for both instructors and students (`EnsureEnrolledAccess`, no `/grades/me` endpoint) — mobile enforces strict client-side student privacy filtering (`studentUserId == currentUserId`) before caching or emitting; `PUT .../gradebook/grade-items/{gradeItemId}/students/{studentUserId}/grade` assigns scores; `PUT .../gradebook/grade-items/{gradeItemId}/total-points` updates max points and proportionally rescales existing scores (`round(score * newTotal / oldTotal, 2)`); `PUT .../gradebook/grade-items/reorder` reorders columns; `POST .../gradebook/external-grades` imports `.xlsx` via multipart field `'file'`; and `GET .../gradebook/download` streams raw `.xlsx` bytes (`ResponseType.bytes`).
  - Keep `403 INSTRUCTOR_ONLY` (`"Only instructors..."` / `"creator or instructors"`) cleanly separate from `CourseAccessRevokedException`, and normalize inline codes `GRADE_ITEM_NOT_FOUND`, `SCORE_EXCEEDS_TOTAL_POINTS`, `STUDENT_NOT_ENROLLED`, `DUPLICATE_GRADE_ITEM_IDS`, `GRADE_ITEM_NOT_IN_COURSE`, `INVALID_EXCEL_FORMAT`, `STUDENT_NOT_FOUND`, `INVALID_SCORE`, and `NEGATIVE_SCORE`.
- **Backend Course Live Sessions Quirks Verified (`LiveSessionController` — Wave 3B):**
  - Plural `/api/courses/{courseId}/live-sessions` endpoints; `POST .../join` sends `{ clientPlatform }` matching global `X-Greyboard-Client` (`FlutterAndroid` / `FlutteriOS`). Moderator `/join` auto-transitions `Scheduled -> Live` server-side (`CourseLiveSessionsRepositoryImpl` patches `live_sessions_box` in-place + broadcasts `liveSessionsUpdates`).
  - Keep `403 INSTRUCTOR_ONLY` & `PROTECTED_CLIENT_REQUIRED` (`CourseForbiddenClassifier`) and `404`/`422` (`SESSION_NOT_FOUND`, `SESSION_ENDED`, `SESSION_NOT_LIVE`) inline without purging caches; `JoinLiveSessionInfo` (JWT) and `LiveSessionViolation` reports (`_violationsRamCache`) remain strictly Tier-1 RAM-only.

---

## Section 7: Active Plug-in & Domain Protocols

### 7.1 Shell Topology (`MODE_B_HYBRID_DESKTOP_SIDEBAR`) & Role Shells

- **User Shell (`MainAppShell`):**
  - `< 1024px` (Mobile & Portrait Tablet): Floating `GlassNavigationBar` (`Courses`, `Archived`, `Calendar`, `Profile`) + transparent-chrome Topbar (`Notification Bell`, `Theme Toggle` Light <-> OLED only — no Settings gear icon; Settings lives directly inside `Profile`).
  - `>= 1024px` (Landscape Tablet): Permanent sidebar rail (`AppLayout.navigationDrawerWidth`) with `Courses`, `Archived`, `Calendar`, `Profile`, `Drawer Favorites` (pinned courses), and footer `Logout` (no redundant Settings tile).
  - Scrollable tab bodies (including `ProfilePlaceholderScreen`) always apply `AppLayout.bottomShellClearance(context)`.
- **Admin Shell (`AdminAppShell`):**
  - Minimal topbar with `Greyboard Admin`, `Theme Toggle` (Light <-> OLED), `Settings` (retains access to `/settings` + `PreferencesSectionGroup`), and `Logout` button (no student sidebar or notification bell). Local tab switcher for the 5 Admin sections.

### 7.2 Biometric App Lock (Plug-in B)
- `AppLockCubit` enforces configurable background auto-lock (`lockTimeout`, default `15s`) and a `500ms` OS dialog dismissal grace window.
- Root `GreyboardApp` overlays `BiometricLockOverlay` when `lockState.isLocked == true`.
- Keep `FlutterFragmentActivity` in `MainActivity.kt` and `NSFaceIDUsageDescription` in `ios/Runner/Info.plist`.

### 7.3 Local Notifications (Plug-in C) & FCM Push Hook (Plug-in D)
- **Local Notifications:** Initialize timezone DB with UTC fallback, create `greyboard_high_importance_channel`, request OS permission post-splash, and clear stale Android launch intents via `MainActivity.kt`'s `clearLaunchNotificationIntent` MethodChannel. Schedule local reminders for personal calendar events and upcoming assignment/quiz deadlines.
- **FCM Push Hook:** Top-level `@pragma('vm:entry-point')` background handler, zero `dart:io`, degrades cleanly into a no-op until Firebase config files are added.

### 7.4 Remote Endpoint Failover (Plug-in E)
- `RemoteEndpointService` enforces strict `https://` on manifest/fallback URLs, caches versioned endpoints in `FlutterSecureStorage`, probes `GET /health` cleanly, and defaults `!kReleaseMode` dev builds (when `.env`/`API_BASE_URL` are unset) to `http://10.0.2.2:5112` on Android (`http://localhost:5112` on iOS/desktop). `FailoverInterceptor` never retries non-idempotent `POST` without an idempotency key.

### 7.5 Multipart Media Upload (Plug-in F)
- Pre-validate every picked file via `MediaFileValidator` (magic-byte header verification + `MediaLimits` caps up to 500 MB) and `VideoDurationReader` (pure-Dart MP4/MOV/WebM parser). Dispatch via `MultipartUploadHelper` (zero `dart:io`).

### 7.6 Social Auth SSO — Google & Microsoft
- Abstract both providers behind `ISocialAuthProvider` in `features/auth/domain/repositories/` so BLoCs never import `google_sign_in` or `flutter_web_auth_2` directly.
- Register Android OAuth `CallbackActivity` separately from `MainActivity` deep links (`/confirm-email`, `/reset-password`, `/confirm-email-change`) so OAuth callbacks never collide with `GoRouter`.

### 7.7 Proctored Quiz Runner & Anti-Cheat Timer
- **One-Time Launch Guard:** Mirror web's `quizLaunchGuard` using an in-memory one-time launch token per quiz attempt.
- **Wall-Clock Countdown:** Compute remaining time strictly from `endAtUtc.difference(DateTime.now().toUtc())` (never `Timer.periodic` tick counts). At `0`, align with web (`f4e1928`) auto-submit on timer expiration (with 120s submission grace window).
- **Continuous Proctoring Recording:** When `enableCheatDetection == true`, require camera permission before rendering questions; record continuous lower-bitrate video-only stream (`640×360 @ 15fps`, `350 kbps`, `audio: false`) and upload as `video` in `FormData` on Submit (with 2s stop fallback).
- **Immediate Background Termination:** Listen to root `AppLifecycleNotifier` on **all** quizzes. If `AppLifecycleState.paused` or `inactive` (app switch / notification shade / home button) fires, immediately stop recording, wipe in-memory answers, show `"Session Ended"`, and exit after 3s without submitting.
- **WakeLock:** Enable `WakelockPlus.enable()` on quiz start and always call `WakelockPlus.disable()` in `dispose()`.

### 7.8 PDF Export & OS Home Screen Widgets
- **PDF Export:** Pure-Dart builders under `presentation/utils/<feature>_pdf_generator.dart`, executed inside `compute()` isolate, handed to `printing` / `share_plus` (for Grade Summaries, Schedules, Plagiarism/Proctoring Reports).
- **OS Home Screen Widgets:** `home_widget` displaying "Upcoming Deadlines / Today's Schedule". Default `widget_is_authenticated: false` (fail-closed on cold install and `logoutAndWipe()`), declare Android `BroadcastReceiver` as `android:exported="false"`, 1500ms deep-link dedup, and sync active theme hex tokens on theme change.

---

## Section 8: Unified UI System, Custom Theme Engine & Verified Widget Catalog

### 8.1 Greyboard Theme Engine & Form Ergonomics (`lib/core/theme/`, `lib/core/widgets/`)

- **AppBar Toggle (Strictly 2 Modes):** `SwapThemeIcon` in AppBar calls `ThemeCubit.toggleLightOled()`, switching strictly between:
  1. **`AppThemeMode.light`:** Authentic monochrome palette extracted from `apps/web` (`#0F1117` charcoal primary, `#F5F6F8` canvas, `#FFFFFF` cards/inputs, `#E2E5EA` hairline borders — zero `#3B82F6` brand accent).
  2. **`AppThemeMode.dark` (OLED):** Derived directly from `light` on pure `#000000` OLED canvas (`#0D0D0F`/`#141417` cards, `#111114` inputs, `#27272A` hairline borders, crisp `#FAFAFA` primary CTA with `#09090B` `onPrimary` ink).
  - **NO normal dark mode (`darkGray` is REMOVED).**
- **Settings-Only Signature Themes & Language Switch:** Signature palettes (`obsidianPlum`, `warmEspresso`, `midnightNordic`) remain collapsible inside `AppearanceCard` (empty-selection `Light`/`OLED` `SegmentedButton`), paired with an inline 2-option `SegmentedButton` (`English` | `العربية`).
- **Global Form Ergonomics & Transparent Chrome:** Standard non-compact inputs (`AppTextField`, `AppNumberField`, `AppDropdown`, `AppDropdownField`) enforce `52–54dp` touch height, `14dp` radius, `15.5sp` text, `13sp w500` calm labels, and native `AutofillGroup` / keyboard `Next` & `Done` traversal. Shell back buttons use transparent `IconButton` chrome matching `SwapThemeIcon`.
- **Native Splash & Launcher Sync:** `NativeThemeBridge` syncs active theme over `com.fcai.greyboard/theme` to `MainActivity.kt`, backed by the production Greyboard native launcher (`flutter_launcher_icons.yaml`) and Light/OLED splash (`flutter_native_splash.yaml`) assets verified on Android emulator.
- **Offline Typography:** Bundled `Inter` (EN), `Tajawal` (AR), and `JetBrainsMono` (`tabularFigures()`). Never add runtime network font fetching.

### 8.2 Verified Core Widget Catalog (`lib/core/widgets/`)

| Category | Pre-Installed Widgets |
| :--- | :--- |
| **Buttons & Actions** | `app_action_button.dart` *(**Solid Destructive CTA Standard**: `AppColors.danger` `#DC2626`, `AppButtonVariant.danger` & `tonalDanger` both use solid `colorScheme.error` fills with `#FFFFFF` foreground/icon and `BorderSide.none`; disabled state uses `onSurface` at `12%` bg / `38%` fg)*, `app_floating_action_button.dart` *(incl. speed-dial `AppFabAction(enabled:, disabledHint:)`, used by `ContentFabMenu` where `Add Content` locks when `modules.isEmpty`)*, `app_inline_link.dart` (`Text.rich`), `swap_theme_icon.dart` *(Light <-> OLED only)*, **`IconButton.filled` quirk (`material_ui: ^1.11.1`)**: `ThemeData.iconTheme.color` overrides `colorScheme.onPrimary` unless explicit `foregroundColor`/`iconColor` are set via `IconButton.styleFrom` |
| **Branding & Badges** | `core/constants/app_assets.dart` *(exposes `greyboardLogo`, `greyboardMonochromeHierarchyLogo`, `greyboardSingleColorLogo`, `googleLogo`, `microsoftLogo`)*, `app_brand_logo.dart` *(`AppBrandLogo({size = 52, colorOverride, monochromeSingleColor = false})`: Light -> `greyboardLogo`; OLED Dark, Signature Palettes (`Midnight Nordic`, `Obsidian Plum`, `Warm Espresso`), or `colorOverride` -> `greyboardMonochromeHierarchyLogo` via `SvgTheme(currentColor: ...)` — NEVER `colorFilter`, which flattens the 3-tier `0.45`/`0.72`/`1.0` opacity hierarchy; `size <= 24` or `monochromeSingleColor` -> `greyboardSingleColorLogo`; used in `LoginForm`, `AuthDesktopHeroPanel`, and `_DesktopSidebar` in `MainAppShell`)*, `app_header_badge.dart` (`AppHeaderBadge`, `.success()`, `.solidCircle()` `56×56` hero circles matching `AppDialog`), `app_user_avatar.dart` (`AppUserAvatar`, promoted in `core/widgets/` with injected `MediaUrlResolver`, DPR-bounded `cacheWidth`/`cacheHeight`, `0ms` initials fallback, composed by `ProfileAvatar` for `0` cross-feature imports) |
| **Inputs & Selection** | `app_text_field.dart`, `app_number_field.dart`, `app_search_bar.dart` *(`52dp` default / `minHeight` `44dp` compact mode, `alwaysShowClear`, `onClearPressed`, `clearButtonKey`, 14dp radius matching `AppTextField`)*, `app_date_picker_field.dart` (`AppDatePickerField`), `app_dropdown.dart` *(incl. `errorText`)*, `app_selection_modal.dart`, `app_popup_menu.dart` *(`showTriggerBackground: false` for borderless `48×48` AppBar triggers; destructive items stay clean red text+icon rows)*, `app_responsive_field_pair.dart` (`AppResponsiveFieldPair`), `segmented_otp_input.dart` *(`Directionality.ltr`, `LayoutBuilder`, `ArabicNumberUtils`, `pasteExtractor`, `hasError` shake, silent `clear()`)*, `password_requirements_checklist.dart`, `course_attachment_picker.dart` *(GraphSphere-adapted Camera / Photo Library / `file_picker: ^13.4.1` using `FileType.any` via `FilePicker.pickFile`/`pickFiles` — **Android SAF quirk**: avoid `FileType.custom` because `MimeTypeMap` hides `.mp3`, `.mkv`, and code files — enforcing allowlists, double-extension checks, magic bytes, & `maxBytesForExtension:` via `MediaFileValidator.validateAttachment` into `greyboard_upload_stage/`)* |
| **Media & Secure Viewers** | `secure_pdf_viewer.dart` *(`syncfusion_flutter_pdfviewer: ^33.2.15`, memoized Android `device_info_plus` probe, `canShowScrollHead: false`, compact vertical `+ / X% / -` zoom capsule)*, `secure_attachment_viewer_screen.dart` *(`/courses/:courseId/attachment-preview`, 0ms `getCachedSync` + `IOfflineVaultReader` offline hit, `preventRecording`-gated `WindowSecurityService` `FLAG_SECURE`, optional AppBar `Save to Device` gated on `allowDeviceDownload`, AppBar `\u2066current / total\u2069` jump-to-page pill, Tier-3 saved page restore via `pdf_reader_state_box`, monochrome image/text/restricted-format parts)*, `media_player_screen.dart` / `media_player_controls.dart` / `media_player_surfaces.dart` *(`/courses/:courseId/media-player`, `video_player: ^2.14.1`, `PopScope` fullscreen-back exit, LTR scrubber + `\u2066elapsed / total\u2069`, `-10s`/`+10s`, `0.75x–2x` speed, mute, `16/9` fallback, audio card without `VideoPlayer` widget, `preventRecording`-gated `FLAG_SECURE`, optional AppBar `Save to Device` gated on `allowDeviceDownload`, `media_player_state_box` saved timestamps, offline `.gbenc` decrypt via `IOfflineVaultReader`)*, `material_restrictions_sheet.dart` *(Course Content per-file `isDownloadable` & `isScreenProtected` dirty-checked editor via `AppEditorSheet`)* |
| **Containers & Layout** | `app_content_card.dart`, `account_security_card.dart` (`AccountSecurityCard`), `app_collapsible_section.dart`, `app_responsive_grid.dart`, `app_segmented_tabs.dart`, `app_sub_tab_bar.dart` *(`AppSubTabBar<T>` / `AppSubTabItem<T>`: full-width equal modern pills w/ `\u2066...\u2069` counts in Classwork, People, & Grades; retired `classwork_segment_pills.dart`)*, `app_action_button.dart` *(`shrinkLabelToFit: true` prevents narrow button overflow)*, `app_step_progress_bar.dart` (`AppStepProgressBar`), `glass_container.dart`, `glass_navigation_bar.dart` *(double-swipe-down collapse, `_collapsedManually` lock, swipe-up/tap expand)*, `FeatureSubScreenShell` *(`centerContent`, `hideMobileTitle`, `showAppBar`, `floatingActionButton`, `enableScroll: false` for sliver-backed screens)*, `AdaptiveLayoutManager` *(`MediaQuery.sizeOf(context).width`: `< 600` / `600–1023` / `>= 1024`)*, `CourseWorkspaceBanner.offlineAction` + `CourseOfflineBannerButton` & `CourseOfflineVaultSheet` *(Step 4B-2)*, `CourseWorkspaceTabBar.tabCounts` + `CourseWorkspaceTabCountsBuilder` *(all 8 workspace tabs incl. combined `assignments + quizzes` Classwork, published Grades counts, & Live Sessions pulsing live dot)* + `WorkspaceTabBlocsCoordinator` *(segment-scoped Classwork refresh & lazy-invalidated Grades re-entry)* + `CourseWorkspaceTabRouter` + `PeopleControlsRow`, **`NotificationsScreen` + `NotificationBellButton` & `NotificationItemTile`** *(Wave A1/3B: `/notifications` 3 responsive `components/` layouts, monochrome `surfaceContainerHigh`/`onSurface` icon badges, Light `#E4E4E7` / Dark-OLED `#111111` `NotificationService` accents, `Mark all read`, paginated `Load more`, & `NotificationsRefreshBus` sync)*, **`Course Live Sessions` UI** *(`LiveSessionsTabSliver`, `LiveSessionCard`, `CreateLiveSessionSheet`, `LiveSessionViolationsSheet`, edge-to-edge `#09090B` dark `LiveSessionRoomScreen` w/ monochrome top-bar `toggleFilmStrip()` / `toggleTileView()`, & borderless `FloatingStudentWatermark` w/ `IgnorePointer` + `12s` `AnimatedAlign`)*, **`core/widgets/calendar/`** *(zero-package pure-Flutter GraphSphere-styled calendar core: `AppCalendarHeader`, `AppCalendarGrid` w/ `PageController(keepPage: false)`, bounded vs. `expandToFill`, decoupled month browsing preserving `selectedDate`, `AppCalendarDayCell` w/ `ClipRect` + `LayoutBuilder` adaptive marker density immune to tight/IME-shrunk heights, `AppCalendarEventCard` w/ optional `secondaryActionLabel`/`onSecondaryAction`, `AppDayEventsSheet.showLive(...)`, `AppCalendarSkeleton` w/ full-screen `6 × 7` `mobile`/`tablet` modes)*, **Course Classwork & Grades Widgets** *(modernized `AssignmentCard`, `AssignmentSubmissionsHeader`, `SubmissionDetailSheet`, `PlagiarismReportSheet`, `QuizCard`, `QuizEditorSheet` w/ `_proposedEndUtc` cheat toggle & dirty-check lock, `QuizQuestionCard` w/ `Visibility.maintain` alignment, `QuizAnswerReviewSheet`, `QuizSubmissionsHeader`, `QuizSubmissionDetailSheet` + `QuizSubmissionDetailQuestionsSection`, `CheatingReportSheet` + `CheatingViolationCapturesSection`, `GradesTabSliver`, `GradesStudentView`, `GradesInstructorControlsRow`, `GradesInstructorStudentCard`, `GradesInstructorItemCard`, & dirty-checked `GradeEditScoreSheet` / `GradeTotalPointsSheet` / `GradeReorderSheet` / `GradeImportSheet`; single-button `isFullWidth: true` outside `Row`, unchanged-score save disabled, & `!widget.bloc.isClosed` guards)* |
| **Dialogs, Sheets & Feedback** | `app_dialog.dart` *(incl. `solidIconBackground: true` hero circles, `AppDialog.confirmLogout`, solid `colorScheme.error` fills with `#FFFFFF` foreground & `BorderSide.none` for all `isDestructive` actions)*, `app_modal_bottom_sheet.dart` *(`showAppModalBottomSheet` / `AppBottomSheetSurface`, `useRootNavigator: true`; **Root-Navigator Sheet Post-Pop Toast Pattern**: callers like `AttendanceCheckInSheet.showAndCheckIn` / `AttendanceAddStudentSheet.showAndAdd` `pop(true)` on a fresh `actionTimestamp` change and fire `SnackBarUtils.showSuccess` after `await` resolves because `ModalRoute.of(context)?.isCurrent` is `false` underneath root-navigator sheets)*, `app_editor_sheet.dart`, `app_loading_status_view.dart` (`AppLoadingStatusView`), `processing_dialog.dart`, `empty_state_indicator.dart`, `skeleton_loader.dart`, `app_refresh_indicator.dart` *(`notificationPredicate` for outer `depth == 0` sliver refresh)*, `app_status_badge.dart` *(theme-aware `>= 4.5:1` Light & OLED/Dark contrast)* |
| **Security & Guards** | `biometric_lock_overlay.dart`, `rbac_guard.dart` |
| **Settings Cards** | `settings/preferences_section_group.dart`, `settings/appearance_card.dart` *(collapsible palettes + inline EN/AR toggle; `language_selection_sheet.dart` removed)*, `settings/biometric_lock_card.dart`, `settings/notifications_preference_card.dart` |

### 8.3 Strict UI & Safe-Space Bans

1. Ban raw `TextField`/`TextFormField`, ASCII-only `[0-9]`/`\d` regex formatters, and raw `int.parse`/`double.parse` on user input — use `AppTextField`, `AppNumberField`, and `ArabicNumberUtils`.
2. Ban raw `PopupMenuButton`, `showMenu`, `DropdownButton`, `DropdownButtonFormField`, and `DropdownMenu` — use `AppPopupMenu` and `AppDropdown(errorText: ...)`.
3. Ban raw `ScaffoldMessenger.of(context).showSnackBar(...)` — use `SnackBarUtils` (root overlay, 600ms dedup).
4. Ban raw `Scaffold` and `AppBar` inside `lib/features/` — always use `FeatureSubScreenShell` (`isStandalone: false` inside `MainAppShell`).
5. Ban bare `SkeletonLoader()` and full-screen/bare `CircularProgressIndicator` status views — use `AppLoadingStatusView` for structured monochrome loading states and keep card borders outside `SkeletonLoader`.
6. Always open modal bottom sheets via `showAppModalBottomSheet` + `AppBottomSheetSurface` (`useRootNavigator: true`, `isScrollControlled: true`, `useSafeArea: true`, capped `600dp` width on `>= 600px`) — ban `Align(heightFactor: null)` or top safe-area padding inside `BottomSheet` builders so `ModalBarrier` always receives scrim taps. Use `AppLayout.bottomShellClearance`, `subScreenBottomClearance`, `bottomSafeClearance`, and `bottomSheetClearance`. Never nest `SafeArea(bottom: true)` with `bottomSheetClearance`.
7. Set DPR-bounded `cacheWidth`/`cacheHeight` and 0ms silhouette placeholders on all network images (profile avatars, course covers, question images).
8. **Centered Short Action/Verification Screens:** Short single-task, verification, and confirmation screens MUST align via `AppLayout.opticalCenterAlignment` (`Alignment(0, -0.18)`) using `FeatureSubScreenShell(centerContent: true, hideMobileTitle: true)` or `AuthAppShell(centerOnMobile: true)` with `AppHeaderBadge` and keyboard-safe scroll containers (`SignupScreen` and tall forms keep `Alignment.topCenter`).
9. **Unified Icons:** All UI icons MUST use `AppIcons.*` (`*_rounded` solid glyphs for non-navigation forms/cards/actions; `*`/`*Fill` pairs reserved strictly for active/inactive navigation destinations); raw `Icons.*` / `CupertinoIcons.*` outside `app_icons.dart` are banned.
10. **Shell Dock Collapse Lock (`MainAppShell` + `GlassNavigationBar`):** Auto-collapse on scroll requires **two distinct intentional downward swipes at bottom** (never 1 swipe) and auto-expands on deliberate upward scroll (`>= 40dp`). Collapsing manually via the chevron button or direct dock drag sets `_collapsedManually = true` so page scrolling keeps the dock collapsed until the user explicitly taps or swipes up directly on the collapsed pill.
11. **One Component Per Layout File & No Pass-Through Layouts:** Every feature screen using `AdaptiveLayoutManager` MUST place its layouts in 3 separate single-class files under `presentation/widgets/components/` (`*_mobile_layout.dart`, `*_tablet_layout.dart`, `*_desktop_layout.dart`). Pure pass-through layout classes and `MediaQuery.sizeOf(context)` width branching inside `*_screen.dart` `build()` are banned.
12. **Screen Size Budget & Reusable Primitives:** Keep `*_screen.dart` thin orchestrators (extract multi-step forms, cards, and bottom sheets into `presentation/widgets/`). Always reuse `AppDatePickerField`, `AppStepProgressBar`, `AppResponsiveFieldPair`, `AppDropdown(errorText: ...)`, `AppLoadingStatusView`, `CourseAttachmentPicker`, `SecurePdfViewer`, `SecureAttachmentViewerScreen`, `MediaPlayerScreen`, and `WorkspaceScrollCoordinator` (per-tab vertical scroll + persistent horizontal `CourseWorkspaceTabBar` offset) instead of duplicating inline pickers or bare `CircularProgressIndicator` status views. Also coalesce repeated `IconButton.filled` custom styles with explicit `onPrimary`/`iconColor` over `primary`.
13. **Expand/Collapse Motion Rule:** All expandable/collapsible containers (`AnnouncementCard`, `CommentThreadNode`, `MaterialModuleCard`, `CourseInfoSheet`, `CourseOfflineVaultSheet`, and future cards) MUST animate expand/collapse smoothly via `AnimatedSize` (`220ms`, `Curves.easeOutCubic`, `AlignmentDirectional.topCenter`) + `ClipRect` + `AnimatedRotation` on chevrons (RTL-aware for directional chevrons) instead of abrupt `if (isExpanded)` swaps.
14. **Monochrome Selection Card Standard & Destructive CTA Rule:** Using `surfaceContainerLowest` / `surfaceContainerLow` / `surfaceContainerHigh` defined in `light_theme.dart` & `oled_theme.dart`, selected option/radio cards (e.g. `VaultScopeOptionCard`, multi-selected waitlist cards) MUST render an elevated surface blended with at most `4%–5%` `colorScheme.primary`, crisp `1.5dp` `colorScheme.primary` border, `FontWeight.w600` `colorScheme.onSurface` title, and solid filled `colorScheme.primary` check circle; unselected cards use `surfaceContainerLow`, `1dp` `outlineVariant` border, and hollow `outline` radio ring (never muddy `primaryContainer` gray washes). All destructive action buttons (`AppActionButton` `danger`/`tonalDanger`, `AppDialog` `isDestructive`) use solid `colorScheme.error` (`#DC2626`) fills with `#FFFFFF` foreground/icon and `BorderSide.none` (leaving `AppPopupMenu` destructive items as clean red text+icon rows).
15. **Unified Workspace Tab Header Standard:** Render live tabular counts (`\u2066N\u2069`) inside `CourseWorkspaceTabBar` pills (seeded `0ms` from cache with zero extra `GET`s for unvisited tabs via `CourseWorkspaceTabCountsBuilder`, wired across all 7 workspace tabs: Announcements, Classwork [`assignments + quizzes`], Content, People, Calendar, Grades, and Attendance), omit redundant section title headers inside tabs, route primary tab creation through a single-action/speed-dial global `AppFloatingActionButton` (`Announcements`, `Classwork`, `Content`, `Calendar`, `Grades` [.xlsx import], `Attendance` with `72dp–88dp` bottom sliver clearance when editable), use unified `AppSubTabBar<T>` full-width modern pills (`Assignments` | `Quizzes`, `Members` | `Requests`, `By Student` | `By Item`) with `\u2066...\u2069` counts, and keep `PeopleControlsRow` morphing smoothly over `220ms` `Curves.easeOutCubic` into an auto-focused `AppSearchBar` and back on close. Also never place `AppActionButton(..., isFullWidth: true)` unwrapped inside a `Row` (`RenderPhysicalShape` `'hasSize'` assertion when only a single Close button renders).
16. **Explicit SVG Asset Bundling & Native Branding Standard:** `pubspec.yaml` lists **only** the 5 runtime SVGs (`greyboard_logo.svg`, `greyboard_monochrome_hierarchy_logo.svg`, `greyboard_single_color_logo.svg`, `google_icon.svg`, `Microsoft_logo.svg`) instead of a directory glob so build-only PNGs (`app_icon.png`, `app_icon_foreground.png`, `app_icon_monochrome.png`, `app_icon_splash.png`, `app_icon_splash_dark.png`, `greyboard_logo.png`) stay excluded from `flutter_assets/`. Native configs use `flutter_launcher_icons.yaml` (`adaptive_icon_foreground_inset: 0`, Android 13+ `adaptive_icon_monochrome`, `#F5F6F8` adaptive background), `flutter_native_splash.yaml` (`#FFFFFF` + `app_icon_splash.png` / `#000000` + `app_icon_splash_dark.png` across legacy, Android 12+, and iOS), and Android notification small-icon resources (`android/app/src/main/res/drawable/ic_stat_greyboard.xml` `24dp` `#FFFFFF` VectorDrawable + `ic_notification_accent` `#0F1117` in `colors.xml` + FCM `<meta-data>` in `AndroidManifest.xml` + `NotificationService` `AndroidInitializationSettings('ic_stat_greyboard')`).
17. **Always-White QR Quiet Zone Rule:** Displayed attendance QR codes (`AttendanceQrDisplayDialog` via `qr_flutter`) MUST render `#000000` modules/eyes inside a pure `#FFFFFF` rounded quiet-zone container (`16dp` padding) in **both** Light and OLED/Dark themes so phone cameras scan reliably.

---

## Section 9: Localization (i18n, RTL & Arabic Fallback)

### 9.1 Core i18n & RTL Rules

- **Config (`l10n.yaml`):** `arb-dir: lib/core/l10n`, `template-arb-file: app_en.arb`, `output-dir: lib/core/l10n/generated`, `output-class: AppLocalizations`.
- **Settings-Only Language Switch:** `LocaleCubit` + `AppearanceCard`'s inline `English` | `العربية` `SegmentedButton` live exclusively inside Settings (`PreferencesSectionGroup`, embedded in User `Profile` and Admin `/settings`).
- **Directional Layout:** Strictly `EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`, `BorderDirectional`, and `TextAlign.start`/`end`.
- **Anti-Double-Flip Icons:** NEVER write manual RTL ternaries or `Transform.flip` on directional Material icons (`matchTextDirection: true` is built-in).
- **Unicode LTR Isolates (`\u2066...\u2069`):** Wrap join codes, student IDs, emails, phone numbers, ISO dates, scores/percentages, and reference codes in `\u2066...\u2069` so Arabic RTL never scrambles punctuation.
- **Arabic/Persian Numerals:** Normalize all numeric input via `ArabicNumberUtils`; format dates/relative time via `DateFormatter`.

### 9.2 Bilingual Backend Column Fallback (`LocalizedFieldResolver`)

Create `lib/core/utils/localized_field_resolver.dart` in Phase 0:
- Signature: `String resolve(Map<String, dynamic> json, String baseKey, {required bool isArabic, String fallback = ''})`
- Behavior:
  1. When `isArabic == true`, check `json['${baseKey}Ar']`, `json['${baseKey}_ar']`, and `json['${baseKey}Arabic']` (or nested `json[baseKey]['ar']` if map).
  2. If a non-null, non-empty trimmed string exists, return it.
  3. Otherwise, fall back seamlessly to `json[baseKey]` (checking camelCase and PascalCase), then `fallback` — **never throwing on missing Arabic columns**.
- **Localized Errors:** Map every HTTP status fallback, network/timeout failure, and known backend error code in `DioErrorParser` to `AppLocalizations` keys so Arabic users see natural Arabic error messages even when the backend returns English default text.

---

## Section 10: Feature Modules Registry & Complete Route Map

### 10.1 Feature Modules Registry (Full Web Parity)

| Phase | Feature Module | Status | Primary Routes | Hive Boxes (User-Scoped) | Offline Tier |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **0** | Core Bootstrap, Theme, i18n, Shell | `DONE` | `/settings` | `settings_box` | Core |
| **1** | `auth` (Login, 2-step Signup, 6-digit OTP & Resend Confirmation, Google & MS SSO, Password Reset OTP/GUID, Complete Profile, Deep Links, Dual Role Shells & Admin API Lock) | `DONE` | `/login`, `/signup`, `/confirm-email`, `/forgetpass`, `/reset-password`, `/confirm-email-change`, `/complete-profile`, `/courses`, `/courses/archived`, `/calendar`, `/profile`, `/settings`, `/admin` | None | Tier 1 (Online-Only) |
| **1–2** | `profile` (Avatar Upload/Delete, Personal Info, Account Security, Post-Boot Hydration `_AuthenticatedSessionHydrator`, Embedded Preferences & Identity Card Logout) | `DONE` | `/profile`, `/change-email`, `/change-password`, `/confirm-email-change` *(User & Admin)* | `profile_box` | Tier 2 (SWR) |
| **2** | `courses` (Active Enrolled, Archived, Creator Archive/Unarchive `POST /archive` & `/unarchive`, `allowDownloads` Sync, Create Course, Join Code + Public Browse, Waitlist) | `DONE` | `/courses`, `/courses/archived` | `courses_box`, `archived_courses_box` *(`/api/course/public` online-only)* | Tier 2 + Tier 3 Lock |
| **3B-1** | `course_workspace` (Shell `/courses/:courseId` & `/:tab`, Collapsible Banner, Pinned 8-Tab Bar, Course Info/Policies, Course Settings `PUT /api/course/{id}` w/ `allowDownloads` & no-op guard, Creator Archive/Unarchive, Leave `POST /api/course/{id}/leave`, Selective Delete `DELETE /api/course/{id}` w/ 0ms student-count sync) | `DONE` | `/courses/:courseId`, `/courses/:courseId/:tab` | `course_details_box` *(cross-box protected)* | Tier 2 + Tier 3 Lock |
| **2** | `calendar` *(Step B — 0 cross-feature imports)*: `CalendarScreen` (`calendar_{mobile,tablet,desktop}_layout.dart`), collapsible `CalendarFilterBar` (defaulting to 1 compact row w/ active summary + `Clear` chip + `220ms` drawer for `All`/`Personal`/`Courses` & course chips), `PersonalEventEditorSheet` (8 color swatches, weekly series CRUD), course jump via `AppRouter.courseCalendarLocation`, `0ms` `personal_calendar_box`, & live course-purge pruning *(replacing removed `user_tab_placeholders.dart`)* | `DONE` | `/calendar` | `personal_calendar_box` | Tier 2 (SWR) |
| **2** | `notifications` *(Wave A1 + Wave 2 FCM Closed-App Push — 0 cross-feature imports)*: Root-singleton `NotificationsBloc` (non-Admin hydrated, reset on logout), `NotificationsRefreshBus` (`5s` throttle / `30s` `AppLifecycleNotifier.onResumed`, `CoursesScreen` & `CalendarScreen` pull-to-refresh), `NotificationBellButton` badge, full-screen `/notifications` `NotificationsScreen` (`notifications_{mobile,tablet,desktop}_layout.dart`), monochrome icon badges, optimistic read & `PATCH /api/notifications/read-all`, paginated `Load more`, `SystemAnnouncement` delivery in feed, `FcmPushCoordinator` + `FcmPushService` (`com.fcai.cu.greyboard` / `greyboard-8b2ad`, `greyboard_notifications` channel, device-token register/rotate/pre-wipe unregister, Android 13+ permission prompt), & pure-core `NotificationRouteResolver` deep-link routing | `DONE` *(Wave A1 & Wave 2)* | `/notifications` + Course Deep Links *(Admin -> `/admin`)* | `notifications_box` | Tier 2 (SWR) |
| **3B-2** | `course_announcements` *(inside `features/courses/` — 0 cross-feature imports)*: Announcements Sliver Feed, Multi-File Attachments, Threaded Comments (`depth 0/1/2` clamped, default 1st-reply preview), Pin, Secure In-App Attachment Viewer & `file_picker: ^13.4.1` / `syncfusion_flutter_pdfviewer: ^33.2.15` | `DONE` | `/courses/:id/announcements`, `/courses/:courseId/attachment-preview` | `announcements_box`, `announcement_comments_box`, `pdf_reader_state_box` *(+ RAM LRU byte cache)* | Tier 2 + Tier 3 Lock *(fail-closed, `allowDeviceDownload = false`)* |
| **3** | `course_content` (4A: Modules CRUD, Materials Single-File Upload/Delete, Drag & Menu Reorder, `ContentFabMenu`, PDF/Image/Text Preview; 4B-1: In-App Video/Audio Player via `video_player: ^2.14.1`, `/courses/:courseId/media-player`, `preventRecording`-gated `FLAG_SECURE`, scoped disk streaming, saved timestamps; 4B-2 + Wave 4: Global Banner `.gbenc` Offline Vault via `cryptography: ^2.9.0`, `EncryptedCourseVaultService`, `CourseOfflineBannerButton`, `CourseOfflineVaultSheet` / `VaultTabPickerList`, & `OfflineVaultClassworkDiscovery` for Announcements, Classwork [prompt attachments + safe quiz/submission metadata], Content, & safe Calendar/Live Sessions list offline viewing/playback) | `DONE` *(4A, 4B-1, 4B-2 & Wave 4)* | `/courses/:id/content`, `/courses/:courseId/media-player` | `course_content_box`, `media_player_state_box`, `offline_vault_index_box` | Tier 2 + Tier 3 Lock |
| **3** | `course_people` *(inside `features/courses/` — 0 cross-feature imports)*: Instructors, Students, Search, Single & Bulk Waitlist Accept/Reject, Student -> Instructor Promotion, Member Removal, Rule 10 + `_inFlightLoads` + `syncCourseStudentCount` | `DONE` | `/courses/:id/people` | `course_people_box` | Tier 2 + Tier 3 Lock |
| **3** | `course_calendar` *(inside `features/courses/` — 0 cross-feature imports)*: Pure-Flutter GraphSphere-styled Course Calendar (`AppCalendarHeader` + `AppCalendarGrid` + day agenda + `AppDayEventsSheet`), Instructor/Creator CRUD (`0..6` `EventType`, weekly recurrence w/ single vs. `updateAllInGroup` & `deleteAll`), read-only `AutoQuiz`/`AutoAssignment` events, `0ms` `course_calendar_box` seeding, Rule 10 + `_inFlightLoads`, & `deleteCalendar=true` purge | `DONE` | `/courses/:id/calendar` | `course_calendar_box` | Tier 2 + Tier 3 Lock |
| **3** | `course_grades` *(inside `features/courses/` — 0 cross-feature imports)*: `CourseGradesBloc`, `GradesTabSliver` (Student summary + categorized published items; Instructor `By Student` \| `By Item` expandable `220ms` cards), inline score edit, total-points proportional rescale, column reorder, `.xlsx` import (`file`) & export (`FilePicker.saveFile`), `0ms` `course_grades_box`, & cross-tab lazy invalidation | `DONE` | `/courses/:id/grades` | `course_grades_box` | Tier 2 + Tier 3 Lock |
| **3** | `course_attendance` *(inside `features/courses/` — 0 cross-feature imports)*: Instructor QR generation (`qr_flutter: ^4.1.0`, UTC wall-clock countdown), manual student add, scan removal, topic delete, `isPublished` badge & `AlreadyPublished` guard; Student published history (`GET /gradebook`) + check-in via `mobile_scanner: ^7.5.1` camera QR & manual 8-char code | `DONE` | `/courses/:id/attendance` | `course_attendance_box` *(history only; QR memory-only)* | Tier 1 (QR & Scanner) + Tier 2/3 (History) |
| **4** | `course_classwork` **Part A (`course_assignments`)** *(Assignments & Submissions inside `features/courses/` — 0 cross-feature imports)*: Modernized 2-line `AssignmentCard`, `ClassworkSegmentPills` w/ Part B `Quizzes` stub, Assignment CRUD + attachments, Student Submit/Resubmit/Delete, `AssignmentSubmissionsScreen` (`mobile`/`tablet`/`desktop`, split `canGrade` pre-deadline vs. `canPublish` post-deadline, `IsPublished` server-truth badge), `SubmissionDetailSheet`, `PlagiarismReportSheet` + `PlagiarismReportParser`, `MediaPreviewScope.classwork`, `hydratedDetailIds`/`hydratedMySubmissionIds`, & session RAM SWR caches | `DONE` *(Part A)* | `/courses/:id/classwork`, `/courses/:id/assignments/:assignmentId/submissions` *(RBAC-guarded against `Admin` & non-instructors)* | `assignments_box` *(metadata + own submission)*; `_submissionsRamCache`, `_submissionDetailRamCache`, & `_plagiarismReportRamCache` *(RAM-only)* | Tier 2 + Tier 3 Lock + Tier 1 (Plagiarism Raw) |
| **4** | `course_classwork` **Part B (`course_quizzes`)** *(Quizzes CRUD, Proctored Runner, Grading & Reactivation inside `features/courses/` — 0 cross-feature imports)*: `CourseQuizzesBloc` (`0ms` edit cache + non-destructive SWR), `QuizEditorSheet` (dirty-check lock, `_proposedEndUtc` cheat toggle, explicit Anti-Cheat confirm dialog), `QuizTakeScreen` (outside shell, `camera: ^0.12.2` `enableAudio: false`, `FLAG_SECURE`, `AppLifecycleNotifier` termination during `active`, testable `IQuizProctoringRecorder`, `QuizAnswerReviewSheet`), `QuizSubmissionsScreen` (`mobile`/`tablet`/`desktop`, written grading inline + overall override post-pop toast, `Publish Grades`, `CheatingReportSheet` + `CheatingReportParser` + auth-gated `CheatingViolationCapturesSection`) | `DONE` *(Part B1, B2 & B3)* | `/courses/:id/classwork`, `/courses/:id/quizzes/:quizId/take`, `/courses/:id/quizzes/:quizId/submissions` *(RBAC-guarded against `Admin` & non-instructors)* | `quizzes_box` *(safe metadata only)*; `_quizDetailRamCache`, `_quizSubmissionsRamCache`, `_quizSubmissionDetailRamCache`, `200 OK`-only `_cheatingReportRamCache`, `_violationCapturesRamCache`, & `_violationCaptureBytesRamCache` *(RAM-only)* | Tier 1 (Runner, Cheating Report & Captures) + Tier 2/3 (Safe Quiz List Metadata) |
| **4** | `course_live_sessions` *(Live Sessions 8th Tab & Full-Screen Jitsi Room inside `features/courses/` — 0 cross-feature imports)*: `webview_flutter: ^4.14.1` (`webview_flutter_android`, `webview_flutter_wkwebview`), `IJitsiRoomController` / `WebViewJitsiRoomController` (Android `displayWithHybridComposition: true`, `p2p: { enabled: false }`, `codecPreferenceOrder: ['VP8', 'H264']`, `disabledCodec: 'AV1'`, `MutationObserver` pre-create `iframe.allow`, `; wv` UA strip, `toggleFilmStrip()` / `toggleTileView()`, debug-only JWT-redacted console forwarding), `LiveMediaPermissionsService` (`com.fcai.greyboard/media_permissions`), `WindowSecurityService` (`FLAG_SECURE` + iOS `isScreenCaptured()` / `screenCaptureChanges`), edge-to-edge `#09090B` dark `LiveSessionRoomScreen`, & borderless `FloatingStudentWatermark` (`IgnorePointer`, `12s` `AnimatedAlign`) | `DONE` *(Wave 3B)* | `/courses/:id/live-sessions`, `/courses/:courseId/live-sessions/:sessionId/room` *(outside shell, Admin-blocked)* | `live_sessions_box` *(safe metadata + mod `Scheduled->Live` join patch)*; `JoinLiveSessionInfo` JWTs & `_violationsRamCache` *(RAM-only)* | Tier 1 (Room & Violations) + Tier 2/3 (Safe Session Metadata) |
| **5** | `admin` (Analytics, Users/Sessions, Course Oversight, Activity Logs, System Announcements) | `PENDING` | `/admin` | None | Tier 1 (Online-Only) |
| **5** | `home_widgets` & `pdf_export` | `PENDING` | OS Widget Deep Links | Shared Widget Prefs (Fail-Closed) | Tier 2 |

### 10.2 Route Guard & Deep-Link Matrix (`AppRouter`)

- **Public (Unauthenticated Only):** `/login`, `/signup`, `/confirm-email`, `/forgetpass`, `/reset-password` (authenticated `Admin` -> `/admin`; authenticated non-Admin -> `/courses`).
- **Public (Always Accessible):** `/confirm-email-change`.
- **Authenticated Non-Admin (`RbacGuard.normalizePath`):**
  - Outside Shell: `/complete-profile`, `/courses/:courseId/quizzes/:quizId/take` (one-time launch guard), `/courses/:courseId/live-sessions/:sessionId/room` (`Admin` blocked via `RbacGuard`).
  - Inside `MainAppShell` & Authenticated Non-Admin Routes: `/courses`, `/courses/archived`, `/calendar`, `/profile`, `/settings`, `/notifications`, `/change-email`, `/change-password`, `/courses/:id` (tabs: `announcements`, `classwork`, `content`, `people` [Creator/Instructor only], `calendar`, `grades`, `attendance`, `live-sessions`), `/courses/:id/assignments/:assignmentId/submissions`, `/courses/:id/quizzes/:quizId/submissions`.
- **Authenticated Admin Only:** `/admin`, `/settings` *(plus shared `/change-email` and `/change-password`; Admin blocked from `/notifications` and all student/course routes)*.
- **Notification Deep Links:**
  - `NewAnnouncement`, `NewAnnouncementComment` -> `/courses/:courseId/announcements`
  - `NewAssignment`, `NewQuiz`, `QuizLaunched`, `AssignmentDeadlineReminder`, `DeadlineExceededForGrading` -> `/courses/:courseId/classwork`
  - `NewContent` -> `/courses/:courseId/content`
  - `GradePublished`, `ExternalGradeAdded`, `GradeUpdated` -> `/courses/:courseId/grades`
  - `AcceptedInCourse`, `AssignedAsInstructor` -> `/courses/:courseId`
  - `StudentJoinedWaitList` -> `/courses/:courseId/people`
  - `NewCalendarEvent` -> `/courses/:courseId/calendar`
  - `SystemAnnouncement` -> mark read only (delivered directly inside `/notifications`; `/api/admin/announcements/active` stays Admin-only).

---

## Section 11: System Wiring Checklist & Bootstrap Sequence

### 11.1 3 Mandatory Touchpoints Per Feature

1. **Storage Registration:** Register any Tier 2 feature Hive box via `storageService.registerUserBox('<feature>_box')` before `openUserBoxes(...)` in `injection_container.dart`.
2. **DI Registration (`lib/core/di/injection_container.dart`):** Strict 4-step order: Data Sources (`LazySingleton`) -> Repository (`LazySingleton` + `SessionManager.registerHydrationReset`) -> Use Cases (`LazySingleton`) -> BLoC/Cubit (`Factory` for screens, `LazySingleton` strictly for global root state).
3. **Route Registration (`lib/core/routing/app_router.dart`):** Primary tabs use `StatefulShellBranch` + `.go(...)`; sub-screens use `.push(...)`. Update `computeRedirect(...)` with `RbacGuard.normalizePath(...)`.

### 11.2 Canonical Bootstrap (`lib/main.dart`, `lib/app.dart` & `tool/main_preview.dart`)

- `bootstrapApp`: `runZonedGuarded` -> `WidgetsFlutterBinding.ensureInitialized()` -> `FlutterNativeSplash.preserve` -> `installGlobalErrorHandlers` (sanitized `AppLogger.describeError`) -> `kDebugMode` `AppBlocObserver` -> `!kReleaseMode` `.env` -> concurrent 300ms `_setOptimalDisplayMode()` + `_initTimezone()` -> `di.initDependencies()` -> guarded plug-in init (`INotificationService`, `IFcmPushService`) -> **`runApp(...)` BEFORE `FlutterNativeSplash.remove()`**.
- `GreyboardApp`: Single root `WidgetsBindingObserver` forwarding lifecycle transitions to `AppLifecycleNotifier`, `AppLockCubit`, and `AutoRefreshController`, and OS brightness to `ThemeCubit`. Clamps `textScaler` to `0.8..1.2`.
- `tool/main_preview.dart`: `DevicePreview.enable(enabled: !kReleaseMode)` before `bootstrapApp(...)`.

---

## Section 12: Non-Negotiable Architecture Rules & Anti-Patterns

1. **Dumb UI & Covariant List Safety:** Presentation never performs HTTP, Hive, or domain math. Repositories return `List<T>.unmodifiable(...)`. Ban `.firstWhere(..., orElse:)` (use `collection`'s `.firstWhereOrNull(...)`).
2. **Fluid Layouts & Breakpoints:** Always use `AdaptiveLayoutManager` (`MediaQuery.sizeOf(context).width`: `< 600` / `600–1023` / `>= 1024`), split feature layouts into 3 single-class files under `presentation/widgets/components/` (`*_mobile_layout.dart`, `*_tablet_layout.dart`, `*_desktop_layout.dart`), cap desktop/landscape-tablet at `maxWidth: 1200`, ban `MediaQuery.sizeOf` width branching inside `*_screen.dart` `build()`, never hardcode fixed `mainAxisExtent` on variable-height cards, and never double-flip directional icons.
3. **DST-Safe Calendar Math:** Always use `DateTime(y, m, d + n)` — NEVER `date.add(Duration(days: n))`.
4. **Cross-Feature Isolation, Session Bridge & DI Hygiene:** Features communicate across boundaries strictly via Domain interfaces/entities — non-auth features MUST NEVER import `features/auth/presentation/bloc/` (even via relative paths); consume `ISessionController` and `AppDialog.confirmLogout(...)` instead, and NEVER import another feature's BLoC, Cubit, or DataSource. Never call `sl<T>()` inside widget `build()` methods (inject dependencies from parent/DI), and never import `package:flutter/painting.dart` inside BLoCs/Cubits.
5. **Testing Discipline:** `bloc_test` + `mocktail`, `package:material_ui/material_ui.dart` + `appLocalizationsDelegates`, `addTearDown(tester.pump)`, bounded `tester.pump(const Duration(milliseconds: 100))` on shimmer skeletons (never `pumpAndSettle` on infinite animations).
6. **Backend Error Key & Message Normalization Law:** Data sources / repositories MUST normalize ASP.NET Identity codes (`DuplicateUserName`, `DuplicateEmail`, `Password*`), `409`/`422` domain errors (`StudentIdRequiredException`, `EntryCodeRequiredException`), and server error prose into canonical camelCase field keys or typed `Failure` subclasses. Presentation (`*_screen.dart`, `*_bloc.dart`, `*_cubit.dart`) MUST NEVER match raw backend error prose or Identity error codes.

---

## Section 13: Testing Standards, Verification Gates & Platform Matrix

### 13.1 Windows & Flutter 3.50 Execution Rules

- Run `flutter test --no-pub` **standalone** (never concurrently with `flutter analyze` on Windows).
- Always run `dart format --output=none --set-exit-if-changed lib test tool` (NEVER `dart format .`).
- **Android Release Baseline:** Gradle `9.5.0`, AGP `9.3.1`, Built-in Kotlin (`android.builtInKotlin=true`, `android.newDsl=false`, legacy Kotlin Gradle Plugin removed — zero KGP warnings), JVM `17`, `compileSdk = 37`, `desugar_jdk_libs:2.1.4`, R8 `isMinifyEnabled = true` + `isShrinkResources = true`.
- **Canonical Production Release Command:**
  ```powershell
  flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols
  ```

### 13.2 4 Mandatory Verification Gates (Every Feature)

1. `flutter gen-l10n`
2. `dart format --output=none --set-exit-if-changed lib test tool`
3. `flutter analyze` (`No issues found!`)
4. `flutter test --no-pub` (100% passing) + milestone `flutter build apk --debug`

### 13.3 Platform & Integration Verification Matrix

| Target / Integration | Status | Last Verified Date & Notes |
| :--- | :--- | :--- |
| Static Analysis, Format & UI Guards (`flutter analyze`, `dart format`, static grep) | `Verified` | 2026-12-17 — Wave 4 (`858` files, `0` changed), `flutter analyze` (`No issues found!`), static guard scan (`0` violations across all created/modified files), & Wave 3B (`856` files, `0` changed, gitignored `.env`) |
| Unit & Widget Tests (`flutter test --no-pub`, Backend `dotnet test`, Web `tsc`) | `Verified` | 2026-12-17 — Wave 4 (`65/65` scoped offline vault, purger, attachment, assignment, quiz & sheet tests) + Wave 3B (`46/46` scoped + `4/4` room tests) + Wave 3A (`120/120` scoped + `19/19` notification + `5/5` bootstrap tests) |
| Android Debug APK (`flutter build apk --debug` / emulator run) | `Verified` | 2026-12-17 — AGP `9.3.1` debug APK (`MainActivity.kt` + `webview_flutter_android` compiled, merged manifest verified w/ `CAMERA`, `RECORD_AUDIO`, `MODIFY_AUDIO_SETTINGS`, `package="com.fcai.cu.greyboard"`) + Pixel 6 API 34 emulator QA passed (JVB screenshare playback, subtle watermark, `FLAG_SECURE`, reversed `#E4E4E7`/`#111111` notification accent, & `PATCH /api/notifications/read-all` `200 OK`) |
| Android R8 Release APK (`flutter build apk --release`) | `UNVERIFIED` | Pending Phase 0 |
| Real Android Release Signing (`android/key.properties`) | `UNVERIFIED` | Pending |
| iOS Build & CocoaPods / SPM | `UNVERIFIED` | Pending |
| Local `.NET` Dev API Auth & Emulator QA | `Verified` | 2026-12-17 — Wave 4 airplane-mode emulator QA passed (Classwork/Quizzes/Calendar/Live Sessions offline sync, `.gbenc` assignment brief playback & `FLAG_SECURE` parity) + 2026-12-16 full Android emulator QA across `auth`, `profile`, `home`, `admin`, `courses`, Workspace, Announcements/PDF, People, Content, Media Player, Offline Vault, Attendance, Calendar, Classwork, & Grades |
| Google + Microsoft SSO, Biometrics, QR & Proctoring on Physical Device | `UNVERIFIED` | Pending |

---

## Section 14: Core Utilities Quick Reference (`lib/core/utils/`)

| File Path | Purpose |
| :--- | :--- |
| `app_bloc_observer.dart` | Debug-only `BlocObserver` logging via `AppLogger` |
| `app_snack_bar.dart` | Styled Liquid Glass toast card rendered by `SnackBarUtils` |
| `arabic_number_utils.dart` | Eastern Arabic (`٠-٩`), Persian (`۰-۹`) normalization + safe `tryParseInt`/`tryParseDouble` |
| `calendar_grid_helper.dart` | *(Course Calendar Step A NEW)* Pure-Dart/lightweight DST-safe `buildMonthGridDays`, `weekdayHeaderSamples`, `groupEventsByLocalDate` (`00:00` end-bleed guard), `parseUtcTimestamp`, `formatDateHeader`, `formatTimeRange`, Egypt/MENA `isWeekend` (`Fri`+`Sat`), `clampDate`/`clampMonth` (`minCalendarYear: 2020`, `maxCalendarYear: 2035`), & `isUuid` |
| `date_formatter.dart` | Locale-aware date/time & custom AR/EN `timeago` helpers |
| `dio_error_parser.dart` | Dual ASP.NET (`List` + `Map`) validation, `extractRetryAfterSeconds` (`429 Retry-After`), & structured error parser with EN/AR `AppLocalizations` fallbacks |
| `field_update.dart` | Explicit `FieldUpdate<T>` wrapper for nullable fields in `copyWith` |
| `jwt_claims_decoder.dart` | *(Feature 1 NEW)* Pure-Dart JWT payload claim extraction (`uid` & case-insensitive `role`) |
| `localized_field_resolver.dart` | *(Phase 0 NEW)* Dynamic Arabic backend column resolver (`*Ar` / `*_ar`) with zero-error fallback to default |
| `logger.dart` | Debug-gated `AppLogger` + secret-redacting `AppLogger.describeError(...)` |
| `media_error_l10n.dart` | `MediaErrorL10nX` mapping `MediaInputErrorCode` & `MediaValidationErrorCode` to localized image/video and general attachment error copy (`attachmentInputErrorMessage`, `attachmentValidationErrorMessage`) |
| `media_file_validator.dart` | Magic-byte header & file-size validation (`MediaLimits.allowedCourseContentExtensions` / `maxBytesForCourseContentExtension`: 30 MB docs, 10 MB image/audio, 500 MB video, 50 MB archives; 5 MB profile avatar cap; header-only `validateAttachment` w/ `fileNameOverride`, `classifyDownloadedBytes`, & 512-byte `classifyDownloadedMediaFile` for `mp4`/`mov`/`webm`/`mkv`/`avi`/`mp3`/`wav`/`aac`) |
| `media_url_resolver.dart` | *(Feature 2 + 3A)* Resolves relative `/uploads/...` media paths against active origin, safely percent-encodes path segments with spaces without double-encoding, & appends cache-bust query versions |
| `search_debouncer.dart` | Configurable search debouncer with `minLength` and 0ms instant clear (`""`) |
| `snackbar_utils.dart` | Root-overlay toast dispatcher with 600ms duplicate suppression |
| `video_duration_reader.dart` | Pure-Dart MP4/MOV/WebM duration parser (Plug-in F) |
| `core/auth/i_session_controller.dart` | Pure-Dart `ISessionController` & `SessionOverview` bridge (implemented by `AuthSessionController`, registered in `injection_container.dart`) |
| `core/auth/profile_session_sync_bus.dart` | *(Feature 2 NEW)* Domain-level profile-to-session broadcast bus syncing `AuthSession` name/email/avatar updates |
| `core/constants/country_dial_constants.dart` | *(Feature 2 NEW)* Shared 197-country list, 27 dial-code presets, `splitE164Phone`, DOB (`13..120y`) & email/title validators |
| `core/domain/password_policy_status.dart` & `core/widgets/password_requirements_checklist.dart` | *(Feature 2 NEW)* Promoted canonical 5-rule password policy & checklist shared across `auth` and `profile` |
| `core/layout_manager/app_layout.dart` | Includes `opticalCenterAlignment = Alignment(0, -0.18)` and safe-area / keyboard clearance helpers |
| `core/network/admin_api_lock_interceptor.dart` | *(Feature 1 NEW)* Client-side Admin API Lock rejecting disallowed non-admin/user endpoints with synthetic `403` |
| `core/network/optional/multipart_upload_helper.dart` | Includes `postSingleAttachmentMultipart` (`file` field), `postMultiAttachmentMultipart` (`attachments`), & `putMultiAttachmentMultipart` (`newAttachments` + repeated `RemoveAttachmentIds` entries) using `MultipartFile.fromFile` / `fromStream` |
| `core/services/secure_attachment_service.dart` | *(Features 3B-2 + 4A + 4B-1 + 4B-2)* Auth-gated attachment downloader (`403`/`404` -> `purgeCourse`), magic-byte gate, session LRU RAM cache (`<= 20` / `<= 48 MB`), `evictAttachment`, `IOfflineVaultReader` offline lookup before network, & Tier-3 saved PDF page lookup/save (`pdf_reader_state_box`) |
| `core/services/secure_media_preview_service.dart` | *(Features 4B-1 + 4B-2)* Disk-streaming (`dio.download` `ResponseType.stream`) loader (`<= 500 MB`) into scope-separated `greyboard_previews/<userId>/<courseId>/<scope>/`, `.part` cleanup, 512-byte magic-byte gate, bounded disk LRU (`750 MB` / `12` files), `IOfflineVaultReader` `.gbenc` offline decryption, & `media_player_state_box` position persistence (`>= 97%`/last-3s clear) |
| `core/services/offline_vault_reader.dart` | *(Feature 4B-1 + 4B-2)* Pure `IOfflineVaultReader` seam implemented by `EncryptedCourseVaultService` and shared by `SecureAttachmentService` and `SecureMediaPreviewService` |
| `core/services/gbenc_format.dart`, `gbenc_chunk_cipher.dart`, `offline_vault_manifest.dart`, `offline_vault_download_helper.dart`, `encrypted_course_vault_service.dart` | *(Feature 4B-2 NEW)* Pure-Dart `cryptography: ^2.9.0` (`Isolate.run`) `1 MB` chunked AES-256-GCM `.gbenc` vault (`GBEN` v1 header, `baseNonce XOR uint64(chunkIndex)`, AAD binding, exact EOF verification, per-user keys under `StorageKeys.offlineVaultMasterKey`, `offline_vault_index_box`, `1500 MB` soft / `2 GB` hard cap) |
| `core/services/window_security_service.dart` | *(Feature 4B-1 NEW)* Ref-counted Android `FLAG_SECURE` (`com.fcai.greyboard/window_security`) service gated strictly by `preventRecording == true`, cleared in `dispose()` and `SessionManager` |
| `core/services/course_cache_security_purger.dart` | *(Features 3A + 3B-1..4 + 4A..4B-2 + Course Calendar + Classwork + Grades)* Diffs unfiltered enrollments & handles `purgeCourseContent` / `purgeCourseAnnouncements` / `purgeCourseClasswork` / `purgeCoursePeople` / `purgeCourseAttendance` / `purgeCourseCalendar` / `purgeCourseGrades` / `purgeMaterials` / `purgeVaultScope` / `purgeVaultItems` / `purgeCourseVault` across all boxes (`assignments_box`, `course_people_box`, `course_attendance_box`, `course_calendar_box`, `course_grades_box`, `offline_vault_index_box`, etc.), `classworkPurgedEvents`, `calendarInvalidatedEvents` (`notifyCourseCalendarInvalidated`), `gradesInvalidatedEvents` (`notifyCourseGradesInvalidated`), `peoplePurgedEvents`, `attendancePurgedEvents`, `calendarPurgedEvents`, `gradesPurgedEvents`, scope-separated `greyboard_previews/`, & `greyboard_vault/` |
| `features/courses/presentation/utils/workspace_tab_blocs_coordinator.dart` & `course_workspace_tab_router.dart` | *(Course Calendar + Classwork + Grades)* Extracted tab BLoC resolution/lazy-load/refresh lifecycle (`WorkspaceTabBlocsCoordinator` w/ segment-scoped Classwork refresh & lazy-invalidated Grades re-entry) & active tab sliver/FAB switchboard (`CourseWorkspaceTabRouter`) slimming `course_workspace_screen.dart`, paired with live counts across all 7 tabs in `CourseWorkspaceTabCountsBuilder` & `CourseCalendarUiHelper.resolveCreatedByMeta` |
| `features/courses/.../{course_grades_bloc,grades_tab_sliver,grade_edit_score_sheet,grade_total_points_sheet,grade_reorder_sheet,grade_import_sheet}.dart` | *(Course Grades NEW)* `CourseGradesBloc` (`0ms` `course_grades_box` sync seed, role-validated privacy filter, in-place score/total-points/reorder patching), `GradesTabSliver` (Rule 15 compliant, Student summary + categorized items vs. Instructor `By Student` \| `By Item` expandable `220ms` cards, `.xlsx` export via `FilePicker.saveFile`), & 4 dirty-checked Root-Navigator Post-Pop Toast sheets |
| `features/courses/.../{classwork_bloc,assignment_submissions_bloc,plagiarism_report_parser}.dart` | *(Course Classwork Part A)* `ClassworkBloc` (`hydratedDetailIds`/`hydratedMySubmissionIds`, modernized `AssignmentCard`, `AssignmentEditorSheet`, `AssignmentSubmitSheet`, `MySubmissionSheet`), `AssignmentSubmissionsBloc` (`/courses/:id/assignments/:aid/submissions` w/ 3 layouts, `canGrade` vs. `canPublish`, `0ms` RAM SWR `_submissionsRamCache`/`_submissionDetailRamCache` & Tier-1 `_plagiarismReportRamCache`, unchanged-score `Save Grade` disabled, outside-`Row` single-button footer fix, `!widget.bloc.isClosed`), & pure-Dart `PlagiarismReportParser` (`archive` & `single` `reportJson`) |
| `features/courses/.../{course_quizzes_bloc,quiz_take_screen,quiz_submissions_bloc,cheating_report_parser}.dart` | *(Course Classwork Part B NEW)* `CourseQuizzesBloc` (`0ms` edit cache, non-destructive background SWR, `QuizCard`, `QuizEditorSheet` w/ `_proposedEndUtc` cheat toggle & explicit Anti-Cheat confirmation, `QuizQuestionCard` w/ `Visibility.maintain` alignment), `QuizTakeScreen` (`/courses/:id/quizzes/:qid/take` outside shell, single video-only consent gate, `camera: ^0.12.2` `enableAudio: false`, `FLAG_SECURE`, `AppLifecycleNotifier` exit lock during `active`, testable `IQuizProctoringRecorder`, `QuizAnswerReviewSheet`), `QuizSubmissionsBloc` + `QuizSubmissionsScreen` (`/courses/:id/quizzes/:qid/submissions` w/ 3 layouts, `QuizSubmissionDetailSheet` inline written grading & post-pop overall override toast, `Publish Grades`, Tier-1 `CheatingReportSheet` + `CheatingViolationCapturesSection`), & pure-Dart `CheatingReportParser` |
| `core/widgets/app_user_avatar.dart` & `app_search_bar.dart` | *(Feature 3B-3 NEW/UPDATED)* `AppUserAvatar` (`MediaUrlResolver`, DPR-bounded cache, `0ms` initials fallback, composed by `ProfileAvatar` for `0` cross-feature imports) & `AppSearchBar` compact `minHeight` / `alwaysShowClear` / `onClearPressed` / `clearButtonKey` extensions |
| `features/courses/domain/repositories/i_course_repository.dart` | *(Feature 3B-3)* Includes `syncCourseStudentCount(courseId, studentCount)` updating `course_details_box`, `courses_box`, & `archived_courses_box` + broadcasting updates without extra HTTP `GET`s |
| `features/courses/presentation/widgets/course_workspace_tab_counts_builder.dart` & `people_controls_row.dart` | *(Feature 3B-3 NEW)* Reactive `0ms` tab pill counts (`CourseWorkspaceTabCountsBuilder`) & Option 1 compact People toggle/search bar with smooth `220ms` open/close morphing (`PeopleControlsRow`) |
| `features/courses/presentation/widgets/attendance_qr_scanner_view.dart`, `attendance_sheet_parts.dart`, & `features/courses/presentation/utils/attendance_ui_helper.dart` | *(Feature 3B-4 NEW)* `AttendanceQrScannerView` (`AppLifecycleNotifier` stop/start, `2.5s` same-code cooldown, reactive torch button hidden when `TorchState.unavailable`, error fallback CTA), `AttendanceCheckInModeSwitch`, `AttendanceCheckInSheet.showAndCheckIn` & `AttendanceAddStudentSheet.showAndAdd` root-navigator post-pop toast pattern, & `AttendanceUiHelper.extractAttendanceCode` |
| `features/calendar/` & `core/routing/app_router.dart` (`courseCalendarLocation`) | *(Global Calendar Step B NEW)* `CalendarScreen` (`calendar_{mobile,tablet,desktop}_layout.dart`), `CalendarFilterBar` (collapsed by default), `PersonalEventEditorSheet` (8 color swatches & weekly recurrence), `CalendarDialogs`, `CalendarBloc`, `CalendarRepositoryImpl` (`personal_calendar_box`, `coursePurgedEvents`/`calendarPurgedEvents` pruning), & pure route jump `/courses/:courseId/calendar` (`0` cross-feature imports; `user_tab_placeholders.dart` removed) |
| `core/theme/app_icons.dart` | Canonical monochrome icon registry (incl. Feature 4A/4B-1, Attendance `qrCode`/`qrScanner`/`personAdd`/`publish`/`timer`/`flashOn`/`flashOff`, & Calendar `eventNote`/`today`/`filterList`/`openInNew`) |
| `features/courses/presentation/utils/content_ui_helper.dart` | *(Features 4A + 4B-1)* `ContentUiHelper.iconForFile(fileName:, mimeType:)` & `iconForExtension` mapping course material/upload icons |
| `features/courses/presentation/widgets/course_offline_banner_button.dart`, `course_offline_vault_sheet.dart`, `course_offline_vault_sheet_parts.dart`, `course_offline_vault_tab_picker.dart`, & `data/repositories/offline_vault_classwork_discovery.dart` | *(Feature 4B-2 + Wave 4)* Course banner trigger pill (`Offline` / `%` / `Saved`), monochrome AES-256 offline vault sheet (`VaultTabPickerList` w/ `metadataCounts` support), & `OfflineVaultClassworkDiscovery` (bounded max-3 assignment detail + student `getMySubmission` hydration, prompt attachments only, safe quiz/calendar/live-sessions metadata) |
| `features/courses/domain/entities/attachment_upload_input.dart` & `course_content_inputs.dart` | *(Features 3B-2 + 4A)* Pure-Dart `AttachmentUploadInput` & `UploadCancelSignal` (bridged to Dio `CancelToken` in Data) |
| `core/services/deep_link_service.dart` | *(Feature 1 NEW)* Cold/warm `app_links` handler with `1500ms` dedup & OAuth callback separation |
| `core/errors/failures.dart` & `exceptions.dart` | Includes `EmailNotConfirmedFailure`/`Exception`, `RateLimitFailure`/`Exception`, `OtpAttemptsExceededFailure`/`Exception`, `StudentIdRequiredFailure`/`Exception`, `EntryCodeRequiredFailure`/`Exception`, `CourseAccessRevokedFailure`/`Exception`, `OfflineVaultQuotaFailure`, `OfflineVaultCancelledFailure`, & `Failure.isPassiveConnectivityFailure` |
| `core/constants/app_assets.dart` & `core/widgets/app_brand_logo.dart` | Explicit 5-SVG brand & SSO asset constants (`greyboardLogo`, `greyboardMonochromeHierarchyLogo`, `greyboardSingleColorLogo`) and theme-aware `AppBrandLogo` (`SvgTheme(currentColor: ...)`, never `colorFilter`) used in `LoginForm`, `AuthDesktopHeroPanel`, and `MainAppShell` `_DesktopSidebar` |
| `core/services/notification_service.dart` | Local notification service wired to `AndroidInitializationSettings('ic_stat_greyboard')` (`24dp` `#FFFFFF` VectorDrawable) & `greyboard_high_importance_channel` |
| `core/widgets/app_header_badge.dart` & `segmented_otp_input.dart` | `AppHeaderBadge.success()` / `.solidCircle()` (`56×56` solid circle + `28dp` white icon) matching `AppDialog`; `SegmentedOtpInput` (`Directionality.ltr`, `LayoutBuilder`, `ArabicNumberUtils`, `pasteExtractor`, `hasError` shake, silent `clear()`) |

---

## Section 15: Living Document Protocol — Updating `Greyboard Agent Instruction.md`

### 15.1 Mandatory User Approval Gate

Whenever a completed feature, bug fix, or milestone introduces a new Hive box, backend API quirk, shared core widget/utility, RBAC route, or toolchain fix:
1. The coding agent MUST **NOT** silently edit `Greyboard Agent Instruction.md`.
2. At the end of the feature summary, list the exact proposed updates (section + concise bullet diff) and ask: *"Approve updating `Greyboard Agent Instruction.md` with these changes?"*
3. Apply the edits only after explicit user approval.

### 15.2 Post-Feature Maintenance Checklist (In-Place Edits Only)

- **Feature Modules Registry (Section 10.1):** Flip completed features from `PENDING` to `DONE` and record actual routes/boxes.
- **Backend API Quirks (Section 6):** Document any newly discovered DTO casing, validation rule, or status-code quirks.
- **Promoted Core Widgets/Utilities (Sections 8.2 & 14):** Add any newly promoted `lib/core/` widget or utility.
- **Platform Verification Matrix (Section 13.3):** Update rows from `UNVERIFIED` to `Verified` with date and notes only after actually executing the command.