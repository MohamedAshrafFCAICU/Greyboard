# FLUTTER STARTER — MASTER ARCHITECTURE & AGENT INSTRUCTION BLUEPRINT

> **Scope & Authority**: This Master Blueprint is the canonical architectural specification for every Flutter application built on top of `flutter_starter` (`git@github.com:Ch1b11/flutter_starter.git`). It is 100% grounded in the verified `flutter_starter` codebase and consolidates battle-hardened production engineering laws across Clean Architecture, encrypted `hive_ce` persistence, offline-first outbox synchronization, hardened JWT/Dio networking, adaptive Liquid Glass UI, RTL/Arabic engineering, Android R8 release hardening, and automated verification gates.

---

## Section 0: How to Use This Master Blueprint (Compiler Instructions for the Senior AI Chat)

This file is a **Master Blueprint**, not a raw prompt for a local coding agent. Follow this exact 3-stage workflow for every new project:

1. **Stage 1 — Compile (Senior AI Chat):** Provide this Master Blueprint together with the new project's PRD / requirements to a Senior AI Chat to compile a clean, project-specific `<ProjectName> Agent Instruction.md`.
2. **Stage 2 — Execute (Local Coding Agent):** Hand the compiled `<ProjectName> Agent Instruction.md` (NEVER this raw blueprint) to the local coding agent to clone `flutter_starter`, run Phase 0 customization/stripping, and build every feature module.
3. **Stage 3 — Maintain (Living Document):** After each completed feature or milestone, the local coding agent proposes targeted updates to `<ProjectName> Agent Instruction.md` and applies them only after explicit user approval (Section 15).

### Mandatory Compilation Rules for the Senior AI Chat

When compiling `<ProjectName> Agent Instruction.md` from this Master Blueprint, you MUST:

1. **Resolve Every Variable & Flag in Section 1:** Read the user's PRD and determine concrete values for every Core Variable, Architectural Mode Flag, Plug-in Toggle (A–F), and Optional Domain Flag. Ask the user only for genuinely ambiguous product decisions.
2. **Emit a Concrete Phase 0 Playbook:** Generate an explicit **Phase 0: Template Clone, Rename & Strip Playbook** tailored to `<ProjectName>` listing the exact files, DI blocks in `lib/core/di/injection_container.dart`, `pubspec.yaml` dependencies, and native Android/iOS entries to delete for every `DISABLED` flag.
3. **Expand `ENABLED` Blocks & Completely Strip `DISABLED` Blocks:**
   - Convert every `ENABLED` `[IF: ...]` block into unconditional, direct engineering rules.
   - **Completely delete** every `DISABLED` `[IF: ...]` block, all compiler meta-instructions (including this Section 0), and every `[IF: ...]` tag from the compiled output so the local coding agent never sees conflicting branches or dead flags.
4. **Substitute Every Placeholder Token:** Replace every occurrence of `<ProjectName>`, `<new_app>`, `com.ch1b1.<new_app>`, `<feature>`, and backend path placeholders with real project values before finalizing.
5. **Preserve Section 15 Intact:** Always keep **Section 15 (Living Document Protocol + Mandatory User Approval Gate)** in the compiled `<ProjectName> Agent Instruction.md` so the local agent maintains it across features.

---

## Section 1: Project Configuration Matrix & `[IF: ...]` Feature/Plug-in Toggle Map

Resolve every variable and toggle below before generating `<ProjectName> Agent Instruction.md`.

### 1.1 Core Project Variables

| Variable | Allowed / Example Values | Description |
| :--- | :--- | :--- |
| `PROJECT_DISPLAY_NAME` | `<ProjectName>` (e.g., `PulseTrack`) | Human-readable app name shown in launcher, UI, and error fallbacks |
| `DART_PACKAGE_NAME` | `<new_app>` (snake_case, e.g., `pulse_track`) | Dart `name:` in `pubspec.yaml` and `package:<new_app>/...` imports |
| `ORG_PACKAGE_ID` | `com.ch1b1.<new_app>` | Android `namespace`/`applicationId`, Kotlin package, MethodChannel prefix, iOS bundle ID |
| `BACKEND_BASE_PATH` | `/api/v1` (or custom REST prefix) | Canonical REST API prefix appended to base URL |
| `BACKEND_STACK` | `NestJS \| ASP.NET Core \| FastAPI \| Other` | Drives DTO casing expectations, pagination limits, and error code parsing |
| `DEFAULT_LOCALE` | `en \| ar` | Default app language (`flutter_starter` ships with `en` default + `ar` built-in) |
| `SUPPORTED_LOCALES` | `[en, ar, ...]` | Active ARB locales in `lib/core/l10n/` and `AppLanguage` enum entries |
| `CURRENCY_CODE` | `EGP / ج.م \| USD / $ \| NONE` | Canonical currency formatter token (omit if non-financial) |

### 1.2 Architectural Mode Flags

| Flag | Options | Impact |
| :--- | :--- | :--- |
| `SHELL_TOPOLOGY` | `MODE_A_FLOATING_GLASS_ONLY \| MODE_B_HYBRID_DESKTOP_SIDEBAR` | Mobile/tablet floating `GlassNavigationBar` everywhere vs. permanent desktop sidebar (`>= 1024px`) |
| `STORAGE_PARTITION_MODE` | `USER_SCOPED \| TENANT_SCOPED \| SINGLE_SCOPE` | Hive box suffix isolation (`_<userId>`, `_<userId>_<tenantId>`, or single-user device scope) |
| `OFFLINE_ID_STRATEGY` | `UUID_TEMP_PREFIX \| NEGATIVE_INTEGER` | Active only when `OFFLINE_FIRST_OUTBOX_ENABLED` (`temp_<uuid>` string IDs vs. negative int IDs) |
| `AUTH_MODE` | `JWT_REFRESH \| API_KEY_ONLY \| LOCAL_ONLY_NO_AUTH` | Controls `AuthInterceptor`, `ITokenStorage`, `AuthEventBus`, and `SessionManager` wiring |

### 1.3 Pre-Wired Starter Shell Plug-ins (A–F) — Verified Keep vs. Strip Spec

All 6 plug-ins below are pre-installed in `flutter_starter` behind interfaces and `sl.isRegistered<...>()` guards.

#### `[IF: OFFLINE_FIRST_OUTBOX_ENABLED]` (Plug-in A — Offline-First Outbox Engine)
- **IF ENABLED (Keep & Wire):** Keep `lib/core/sync/pending_mutation.dart`, `lib/core/sync/sync_service.dart`, `lib/core/widgets/app_sync_status_badge.dart`, and FIFO queue helpers in `lib/core/services/storage_service.dart`. Keep `Optional Plug-in A` in `lib/core/di/injection_container.dart` and `SyncService` hooks in `lib/main.dart` / `lib/app.dart`. Apply Section 4 (Model A) and all 12 rules in Section 5.
- **IF DISABLED (Delete & Switch to Online-First / Read-Cache-Only):**
  - **Delete files:** `lib/core/sync/pending_mutation.dart`, `lib/core/sync/sync_service.dart`, `lib/core/widgets/app_sync_status_badge.dart`. *(KEEP `lib/core/sync/async_lock.dart` — required by `StorageService`.)*
  - **Remove DI block:** `Optional Plug-in A` (`SyncService`) in `lib/core/di/injection_container.dart`, plus `SyncService` references in `lib/main.dart`, `lib/app.dart`, `lib/core/services/session_manager.dart` (nullable `syncService` param), and `test/helpers/mocks.dart`.
  - **`pubspec.yaml`:** No package removals needed (`dio` and `connectivity_plus` remain core).
  - **Native config:** None.
  - **Repository & BLoC Protocol when DISABLED:** Use the **Online-First / Read-Cache-Only** protocol in Section 4.2 (direct remote mutations with per-row optimistic locks, in-place cache update on `2xx`, zero `tempId` / `PendingMutation` overhead).

#### `[IF: BIOMETRIC_LOCK_ENABLED]` (Plug-in B — Biometric App Lock)
- **IF ENABLED (Keep & Wire):** Keep `lib/core/auth/app_lock_cubit.dart`, `lib/core/auth/app_lock_state.dart`, `lib/core/services/biometric_service.dart`, `lib/core/widgets/biometric_lock_overlay.dart`, `lib/core/widgets/settings/biometric_lock_card.dart`, and `test/core/auth/app_lock_cubit_test.dart`. Keep `FlutterFragmentActivity` in `MainActivity.kt` and `NSFaceIDUsageDescription` in `ios/Runner/Info.plist`.
- **IF DISABLED (Delete):**
  - **Delete files:** `lib/core/auth/app_lock_cubit.dart`, `lib/core/auth/app_lock_state.dart`, `lib/core/services/biometric_service.dart`, `lib/core/widgets/biometric_lock_overlay.dart`, `lib/core/widgets/settings/biometric_lock_card.dart`, `test/core/auth/app_lock_cubit_test.dart`.
  - **Remove DI block:** `Optional Plug-in B` (`LocalAuthentication`, `IBiometricService`, `AppLockCubit`) in `lib/core/di/injection_container.dart`, plus `AppLockCubit` / `BiometricLockOverlay` guards in `lib/app.dart` and `test/helpers/mocks.dart`.
  - **`pubspec.yaml`:** Remove `local_auth`.
  - **Native config:** Remove `NSFaceIDUsageDescription` from `ios/Runner/Info.plist`; optionally change `FlutterFragmentActivity` to `FlutterActivity` in `MainActivity.kt`.

#### `[IF: LOCAL_NOTIFICATIONS_ENABLED]` (Plug-in C — Local Notifications)
- **IF ENABLED (Keep & Wire):** Keep `lib/core/services/i_notification_service.dart`, `lib/core/services/notification_service.dart`, `lib/core/widgets/settings/notifications_preference_card.dart`, `NOTIFICATIONS_LAUNCH_CHANNEL` (`com.ch1b1.<new_app>/notifications_launch`) in `MainActivity.kt`, and `isCoreLibraryDesugaringEnabled = true` + `desugar_jdk_libs:2.1.4` in `android/app/build.gradle.kts`.
- **IF DISABLED (Delete):**
  - **Delete files:** `lib/core/services/i_notification_service.dart`, `lib/core/services/notification_service.dart`, `lib/core/widgets/settings/notifications_preference_card.dart`.
  - **Remove DI block:** `Optional Plug-in C` (`FlutterLocalNotificationsPlugin`, `INotificationService`) in `lib/core/di/injection_container.dart`, plus `_initTimezone()` and `INotificationService` hooks in `lib/main.dart`, `lib/app.dart`, `lib/core/services/session_manager.dart`, and `test/helpers/mocks.dart`.
  - **`pubspec.yaml`:** Remove `flutter_local_notifications`, `timezone`, `flutter_timezone`.
  - **Native config:** Remove `NOTIFICATIONS_LAUNCH_CHANNEL` and `clearNotificationIntentIfNeeded()` from `MainActivity.kt` (optionally remove core library desugaring from `android/app/build.gradle.kts` if no other plugin requires it).

#### `[IF: FCM_PUSH_ENABLED]` (Plug-in D — Firebase Cloud Messaging)
- **IF ENABLED (Keep & Wire):** Keep `lib/core/services/optional/i_fcm_push_service.dart`, `lib/core/services/optional/fcm_push_service.dart`, and `Optional Plug-in D` in `injection_container.dart`. Add native `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist` when Firebase is provisioned (runs as a safe zero-`dart:io` no-op until configured).
- **IF DISABLED (Delete):**
  - **Delete files:** `lib/core/services/optional/i_fcm_push_service.dart`, `lib/core/services/optional/fcm_push_service.dart`.
  - **Remove DI block:** `Optional Plug-in D` (`IFcmPushService`) in `lib/core/di/injection_container.dart`, plus `IFcmPushService` hooks in `lib/main.dart`, `lib/app.dart`, and `test/helpers/mocks.dart`.
  - **`pubspec.yaml`:** Remove `firebase_core`, `firebase_messaging`.
  - **Native config:** None unless Firebase Gradle plugin was already added.

#### `[IF: REMOTE_ENDPOINT_FAILOVER_ENABLED]` (Plug-in E — Remote Endpoint Discovery & Failover)
- **IF ENABLED (Keep & Wire):** Keep `lib/core/services/optional/remote_endpoint_service.dart`, `lib/core/network/optional/failover_interceptor.dart`, and supply a project `RemoteEndpointConfig` in `lib/core/di/injection_container.dart`.
- **IF DISABLED (Delete):**
  - **Delete files:** `lib/core/services/optional/remote_endpoint_service.dart`, `lib/core/network/optional/failover_interceptor.dart`.
  - **Remove DI block:** `Optional Plug-in E` (`RemoteEndpointService`, `FailoverInterceptor`) in `lib/core/di/injection_container.dart` and optional `remoteEndpointService` parameters in `lib/core/network/api_client.dart` / `auth_interceptor.dart`.
  - **`pubspec.yaml` / Native config:** None.

#### `[IF: MULTIPART_MEDIA_UPLOAD_ENABLED]` (Plug-in F — Validated Multipart Media Upload)
- **IF ENABLED (Keep & Wire):** Keep `lib/core/network/optional/multipart_upload_helper.dart`, `lib/core/constants/media_limits.dart`, `lib/core/utils/media_file_validator.dart`, and `lib/core/utils/video_duration_reader.dart`. When combined with `OFFLINE_FIRST_OUTBOX_ENABLED`, copy queued files into persistent `app_assets/$scopeId/` storage (never OS temp cache).
- **IF DISABLED (Delete):**
  - **Delete files:** `lib/core/network/optional/multipart_upload_helper.dart`, `lib/core/constants/media_limits.dart`, `lib/core/utils/media_file_validator.dart`, `lib/core/utils/video_duration_reader.dart`.
  - **Remove DI block:** `Optional Plug-in F` (`MultipartUploadHelper`) in `lib/core/di/injection_container.dart`.
  - **`pubspec.yaml`:** Remove `image_picker`.
  - **Native config:** None.

### 1.4 Optional Core & Domain Module Flags

| Flag | Status in `flutter_starter` | Keep / Delete or Create-on-Demand Action |
| :--- | :--- | :--- |
| `[IF: GUEST_MODE_ENABLED]` | Pre-installed | Keep `guest_feature_guard.dart`, `guest_locked_view.dart`, and `'guest'` Hive partition; delete those 2 widgets if disabled |
| `[IF: RBAC_ENABLED]` | Pre-installed | Keep `rbac_guard.dart` (`RbacGuard<TRole>` + `normalizePath`) and `test/core/widgets/rbac_guard_test.dart`; delete if disabled (note: keep `normalizePath` in `AppRouter` if deep links are used). Optional dynamic `PermissionsService` — create when needed |
| `[IF: DRAWER_FAVORITES_ENABLED]` | Pre-installed | Keep `lib/core/shell/optional/drawer_favorites_cubit.dart`; delete if disabled |
| `[IF: SOCIAL_AUTH_SSO_ENABLED]` | Create on demand | Add `google_sign_in` / `sign_in_with_apple` / `flutter_web_auth_2`, adapter layer, and dedicated OAuth `CallbackActivity` separated from `MainActivity` deep links |
| `[IF: REALTIME_SOCKET_ENABLED]` | Create on demand | Add SignalR / WebSocket / SSE client with single-flight JWT refresh, reconnect delta sync, `CancelToken`, and `SessionManager.registerDisconnectCallback` cleanup |
| `[IF: OS_HOME_SCREEN_WIDGETS_ENABLED]` | Create on demand | Add `home_widget`, fail-closed `widget_is_authenticated: false`, non-exported Android action `BroadcastReceiver`, 1500ms deep-link dedup, and theme hex sync |
| `[IF: DOCUMENT_EXPORT_PDF_ENABLED]` | Create on demand | Add `pdf` + `printing`, pure-Dart generator offloaded via `compute()` isolate |
| `[IF: GAMIFICATION_ENGINE_ENABLED]` | Create on demand | Create pure-Dart `lib/core/gamification/gamification_config.dart` mirroring backend 1:1 with integer truncation (`seconds ~/ 60`) |
| `[IF: TIMER_ANTI_CHEAT_ENABLED]` | Create on demand | Wall-clock delta calculation (`DateTime.now().difference(startedAt)`), single root `AppLifecycleNotifier`, server heartbeats, WakeLock continuity across tabs |
| `[IF: HIERARCHICAL_TREE_OR_MARKDOWN_ENABLED]` | Create on demand | Keyed `AsyncLock` mutexes, cycle-detection `visited` sets, IME composing-range guard, and `asset://` / `^tsk_` interlocks |

---

## Section 2: Phase 0 — New Project Creation, Rename & Immediate Customization Playbook

**CRITICAL RULE:** Always initialize a new project by cloning or copying the **entire** `flutter_starter` repository (`git@github.com:Ch1b11/flutter_starter.git`) — **NEVER copy `lib/` alone** (copying `lib/` alone loses hardened Gradle/R8 rules, `MainActivity.kt`, split `network_security_config.xml`, `l10n.yaml`, `analysis_options.yaml`, `flutter_native_splash.yaml`, CI workflow, and bundled offline fonts).

When copying manually, exclude `.git/`, `build/`, `.dart_tool/`, `.env`, `android/key.properties`, and `plan.md`, then run `git init`.

### 2.1 What to Keep & Rename vs. What to Edit / Replace Immediately

| Area | Exact Files in `flutter_starter` | Mandatory Phase 0 Action |
| :--- | :--- | :--- |
| **Dart Package & Imports** | `pubspec.yaml`, `lib/**`, `test/**`, `tool/main_preview.dart` | Change `name:` and `description:` in `pubspec.yaml` to `<new_app>`. Global replace `package:flutter_starter/` -> `package:<new_app>/` and `FlutterStarter` -> `<ProjectName>` across `lib/`, `test/`, and `tool/`. |
| **Placeholder Showcase** | `lib/features/home/presentation/screens/home_placeholder_screen.dart`, `settings_placeholder_screen.dart` | Keep during Phase 0 smoke verification; replace with real `<ProjectName>` feature screens once Feature 1 begins. |
| **Plug-in Stripping (A–F)** | Per Section 1.3 & 1.4 | Delete files, DI blocks, `pubspec.yaml` packages, and native hooks for every `DISABLED` flag. |
| **Android Package & Native** | `android/app/build.gradle.kts`, `android/app/proguard-rules.pro`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/kotlin/com/ch1b1/flutter_starter/MainActivity.kt` | Rename `com.ch1b1.flutter_starter` -> `com.ch1b1.<new_app>` in `build.gradle.kts` (`namespace` & `applicationId`), `proguard-rules.pro` (`-keep class com.ch1b1.<new_app>.**`), and `MainActivity.kt`. **Move `MainActivity.kt`** into `android/app/src/main/kotlin/com/ch1b1/<new_app>/MainActivity.kt` and delete the old folder. Update `android:label` in `AndroidManifest.xml`. |
| **MethodChannels & Notification Channel** | `MainActivity.kt`, `lib/core/theme/native_theme_bridge.dart`, `lib/core/services/notification_service.dart`, `lib/core/services/optional/fcm_push_service.dart` | Update `com.ch1b1.flutter_starter/theme` -> `com.ch1b1.<new_app>/theme`, `com.ch1b1.flutter_starter/notifications_launch` -> `com.ch1b1.<new_app>/notifications_launch`, `flutter_starter_native_theme` -> `<new_app>_native_theme`, and `flutter_starter_high_importance_channel` -> `<new_app>_high_importance_channel`. |
| **iOS Native Config** | `ios/Runner/Info.plist`, `ios/Runner.xcodeproj/project.pbxproj` | Update `PRODUCT_BUNDLE_IDENTIFIER` to `com.ch1b1.<new_app>`, `CFBundleDisplayName` / `CFBundleName` to `<ProjectName>`, and keep `CADisableMinimumFrameDurationOnPhone = true` (+ `NSFaceIDUsageDescription` if Plug-in B is enabled). |
| **Native Splash & Icons** | `flutter_native_splash.yaml`, `assets/icons/` | Drop light/dark theme-cut logos (`splash_logo_light.png`, `splash_logo_dark.png`, `app_icon.png`) into `assets/icons/`, update `color`/`color_dark` hexes in `flutter_native_splash.yaml`, and run `dart run flutter_native_splash:create`. **Native OS splash only — NEVER build a custom Flutter splash screen route or startup animation.** |
| **Theme Palettes** | `lib/core/theme/{app_colors,theme,theme_state,theme_cubit,native_theme_bridge}.dart` | Replace the 6 starter palettes (`light`, `darkGray`, `dark`/OLED, `obsidianPlum`, `warmEspresso`, `midnightNordic` marked with `// TEMPLATE NOTE:`) with `<ProjectName>`'s brand design system while preserving `GlassTheme.fromScheme(...)`, `AppSpacing`, `AppTypography`, `NativeThemeBridge`, and OS brightness tracking. |
| **Offline Fonts** | `assets/fonts/` (`Inter`, `Tajawal`, `JetBrainsMono`), `lib/core/theme/app_typography.dart` | Keep bundled offline fonts as-is, or swap TTFs + `pubspec.yaml` `fonts:` + `app_typography.dart` together. Never add runtime network font fetching. |
| **Tooling, Lint, CI & Env** | `analysis_options.yaml`, `l10n.yaml`, `.env.example`, `.github/workflows/ci.yml`, `android/key.properties.example`, `tool/main_preview.dart` | Keep as-is. Copy `.env.example` -> `.env` locally for dev only (**NEVER** commit `.env` or list `.env` under `pubspec.yaml` `assets:`). Copy `android/key.properties.example` -> `android/key.properties` for local release signing. |

### 2.2 Phase 0 Mandatory Verification Exit Gate

Do NOT begin Feature 1 until ALL 6 commands exit with code `0`:

```powershell
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test --no-pub
flutter build apk --debug
```

---

## Section 3: Core Architectural Pillars & Verified `flutter_starter` Tech Stack

### 3.1 Toolchain & Verified Package Baseline (`pubspec.yaml`)

- **SDK Constraints:** `sdk: ^3.14.0`, `flutter: ">=3.50.0"`
- **UI & Design System:** `material_ui: ^1.11.1`, `cupertino_ui: ^1.1.7`, `cupertino_icons: ^2.0.0`, `shimmer: ^4.0.0`
- **Architecture & State:** `flutter_bloc: ^9.1.1`, `get_it: ^9.3.0`, `dartz: ^0.10.1`, `equatable: ^3.0.0`, `collection: ^1.19.1`
- **Routing & Networking:** `go_router: ^18.1.4`, `dio: ^5.11.1`, `connectivity_plus: ^7.3.2`, `uuid: ^4.6.0`
- **Persistence & Security:** `hive_ce: ^2.24.0`, `hive_ce_flutter: ^2.6.0`, `flutter_secure_storage: ^11.2.0`, `path_provider: ^2.1.6`
- **Platform, Bootstrap & Localization:** `intl: ^0.20.3`, `timeago: ^3.7.1`, `flutter_dotenv: ^6.0.2`, `flutter_native_splash: ^2.4.8`, `flutter_displaymode: ^0.7.0`
- **Optional Plug-ins:** `local_auth: ^3.0.2` (B), `flutter_local_notifications: ^23.0.3` + `timezone: ^0.11.2` + `flutter_timezone: ^5.1.1` (C), `firebase_core: ^5.2.0` + `firebase_messaging: ^17.1.0` (D), `image_picker: ^1.2.4` (F)
- **Dev Dependencies:** `flutter_lints: ^6.0.0`, `bloc_test: ^10.0.0`, `mocktail: ^1.0.4`, `device_preview: ^3.0.0`, `flutter_launcher_icons: ^0.14.4`

### 3.2 Flutter 3.50 Decoupled UI Package Standard

- Always import `package:material_ui/material_ui.dart` and `package:cupertino_ui/cupertino_ui.dart` across all app and test files.
- **NEVER** import the deprecated monolithic Flutter material or cupertino libraries in `lib/`, `test/`, or `tool/`.
- Always pass `appLocalizationsDelegates` from `lib/core/l10n/l10n_extension.dart` to `MaterialApp` / `MaterialApp.router` so `GlobalMaterialLocalizations`, `GlobalCupertinoLocalizations`, `GlobalWidgetsLocalizations`, and `AppLocalizations` are wired consistently.

### 3.3 Feature-First Clean Architecture & Functional Error Handling

- **Dependency Rule:** `Presentation -> Domain <- Data`. The Domain layer is 100% pure Dart with zero framework imports (no Flutter, no `material_ui`, no `dio`, no `hive_ce`).
- **Value Equality (`equatable ^3.0.0`):** Always use `extends Equatable` (never removed mixins from older versions).
- **Functional Errors:** Standardize strictly on `dartz` `Either<Failure, T>` across all repositories and use cases. Never mix `fpdart` into the codebase.

### 3.4 State Management: BLoC vs. Cubit Decision Matrix

| Use **BLoC** (`Bloc<Event, State>`) When... | Use **Cubit** (`Cubit<State>`) When... |
| :--- | :--- |
| Multi-event CRUD workflows (Load, Refresh, LoadMore, Create, Update, Delete, Search) | Simple preference or UI toggles (`ThemeCubit`, `LocaleCubit`, `AppLockCubit`, `DrawerFavoritesCubit`) |
| Complex async orchestration, request-epoch cancellation, or background streams | Single-axis ephemeral screen controls (selected filter pill, expand/collapse state) |
| Auditability of named user intents & `AppBlocObserver` transition tracing matters | Zero event boilerplate is warranted |

- Attach `const AppBlocObserver()` (`lib/core/utils/app_bloc_observer.dart`) strictly in `kDebugMode` inside `lib/main.dart`.
- Use `FieldUpdate<T>` (`lib/core/utils/field_update.dart`) in `copyWith` whenever a nullable field must distinguish between "omitted (keep current)" and "explicitly cleared to `null`".

### 3.5 Hybrid Dual-Tier DI Lifecycle (`GetIt` `sl`)

Centralized in `lib/core/di/injection_container.dart`. Register dependencies in this strict order:
1. Core infrastructure (`FlutterSecureStorage`, `ITokenStorage`/`SecureTokenStorage`, `Connectivity`, `AuthEventBus`, `INetworkInfo`, `StorageService`, `ApiClient`, `SessionManager`, `AppLifecycleNotifier`, `AppRouter`) + active Optional Plug-ins (A–F).
2. Feature Data Sources (`RemoteDataSource`, `LocalDataSource` -> `registerLazySingleton`).
3. Feature Repositories (`RepositoryImpl` -> `registerLazySingleton`).
4. Feature Use Cases (`registerLazySingleton`).
5. State Holders:
   - **Global Root Tier (`registerLazySingleton`):** `ThemeCubit`, `LocaleCubit`, `AppLockCubit`, `AuthBloc`, and continuous cross-tab state.
   - **Feature Screen Tier (`registerFactory`):** Standard feature BLoCs/Cubits so every pushed route gets fresh state and releases memory on pop.

### 3.6 Encrypted Hive CE Storage (`StorageService`) & Platform Safety

- Backed by `hive_ce` + `hive_ce_flutter` (NEVER legacy Hive v2).
- **JSON-Only `Box<String>`:** Serialize all entities via `json.encode`/`json.decode`. **NEVER** use `@HiveType`, `HiveObject`, or binary `TypeAdapter`s.
- **AES-256 Encryption by Default:** `StorageService.initEncryption(secureStorage)` generates/loads a 32-byte key in `FlutterSecureStorage` (`StorageKeys.hiveEncryptionKey`), wraps boxes with `HiveAesCipher`, and automatically catches/recreates corrupt or key-mismatched boxes (essential alongside Android `resetOnError: true`). Supports `bypassEncryptionForTest: true` in unit tests.
- **Generic Box Registry & Concurrency:** Features register boxes via `storageService.registerUserBox('<feature>_box')` and read via `storageService.getUserBox('<feature>_box')`. Box open/close/switch operations serialize through `_lifecycleLock` (`AsyncLock`).
- **Web-Safe Platform Checks:** Prefer `!kIsWeb && defaultTargetPlatform == TargetPlatform.android` over `dart:io` `Platform.isAndroid` anywhere code may run on Web or in cross-platform unit tests.

### 3.7 True Connectivity (`INetworkInfo`) & Zero-Flash Cache Seeding (`SyncCacheSnapshot<T>`)

- `INetworkInfo` (`lib/core/network/network_info.dart`) combines `connectivity_plus` radio checks with a bounded DNS lookup to detect captive portals and dead routers.
- **0ms Cache Rule:** `getCached*()` MUST NEVER await `networkInfo.isConnected`.
- **Zero-Flash Seeding (`lib/core/cache/sync_cache_provider.dart`):** Implement `SyncCachedRepository<T>` (`getCachedSync()` returning `SyncCacheSnapshot<T>`) so BLoCs can seed initial `Loaded` state synchronously inside `super(...)` when `storageService.isScopedBoxReadySync` is true — eliminating cold-frame skeleton flicker.

---

## Section 4: Canonical Feature Directory Structure & Layer-by-Layer Protocol

Every feature resides under `lib/features/<feature_name>/`:

```text
lib/features/<feature_name>/
├── data/
│   ├── datasources/
│   │   ├── <feature>_local_data_source.dart      # Hive CE Box<String> CRUD + smart merge
│   │   └── <feature>_remote_data_source.dart     # Dio REST calls + DioErrorParser
│   ├── models/
│   │   └── <feature>_model.dart                  # DTO: fromJson, fromLocalJson, toJson, toLocalJson, _schemaVersion
│   └── repositories/
│       └── <feature>_repository_impl.dart        # Traffic cop: cache, Rule 10 hydration, outbox/remote
├── domain/
│   ├── entities/
│   │   └── <feature>.dart                        # Pure Dart entity (extends Equatable)
│   ├── repositories/
│   │   └── i_<feature>_repository.dart           # Either<Failure, T> + resetHydration() + change streams
│   └── usecases/                                 # Single-responsibility callable classes (one call() method)
│       ├── get_cached_<feature>s_usecase.dart
│       ├── get_<feature>s_usecase.dart
│       ├── create_<feature>_usecase.dart
│       ├── update_<feature>_usecase.dart
│       └── delete_<feature>_usecase.dart
└── presentation/
    ├── bloc/
    │   ├── <feature>_bloc.dart
    │   ├── <feature>_event.dart
    │   └── <feature>_state.dart
    ├── screens/
    │   └── <feature>_screen.dart                 # Lean orchestrator using FeatureSubScreenShell + AdaptiveLayoutManager
    ├── utils/
    │   └── <feature>_ui_helper.dart              # Static status mappers, formatters, badge resolvers
    └── widgets/
        ├── <feature>_skeleton.dart               # Component-matched shimmer skeleton
        ├── <feature>_card.dart                   # Atomic item card
        ├── <feature>_editor_sheet.dart           # Modal bottom sheet using AppEditorSheet
        └── components/                           # Mandatory 3 responsive layout files
            ├── <feature>_mobile_layout.dart      # < 600px
            ├── <feature>_tablet_layout.dart      # 600px–1023px
            └── <feature>_desktop_layout.dart     # >= 1024px (ConstrainedBox maxWidth: 1200)
```

### 4.1 Domain Layer Rules

1. **Entities:** `extends Equatable`, immutable `final` fields, pure Dart calculations only.
2. **Repository Interfaces:** Return `Future<Either<Failure, T>>`, expose `void resetHydration()`, and expose lightweight broadcast streams (e.g., `Stream<String> get deletedIds`, `Stream<T> get updatedItems`) for cross-screen sync.
3. **Use Cases:** Strictly one public `call(...)` method per class; inject `I<Feature>Repository`.

### 4.2 Data Layer Rules

#### Models (DTOs)
- Extend the Domain Entity and implement `fromJson`, `fromLocalJson`, `toJson({bool forUpdate = false})`, `toLocalJson`, `fromEntity`, `copyWith`, and `bool isSynced`.
- **Local Schema Versioning:** Write `'_schemaVersion': 1` inside `toLocalJson()`. Parse defensively with null-coalescing defaults in `fromLocalJson()`. Strip `_schemaVersion`, `isSynced`, and client-only fields inside `toJson(forUpdate: true)`.
- **Resilient Multi-Type `_parseBool`:** Always parse backend booleans safely across `bool`, `int` (`0`/`1`), and `String` (`"true"`, `"false"`, `"1"`, `"0"`, `"active"`, `"inactive"`).
- **Canonical Backend Enums/Categories:** Never infer domain categories or statuses by matching localized Arabic/English display text — always bind to canonical backend enum/code fields.
- **24-Hour Wire vs. 12-Hour UI Time Formatting:** Always transmit time-of-day strings to REST APIs in canonical 24-hour `HH:mm` (or ISO-8601 UTC) format; format to 12-hour localized display strictly in the presentation layer.

#### Local Data Source (`Box<String>`)
- **Mixed Key Namespace Safety:** Hive separates `int` and `String` key namespaces. Collect keys to delete in `List<dynamic> keysToRemove` (never `List<String>`).
- **Alias Key Purge:** When deleting or replacing an entity `id`, purge all possible key aliases: `id`, `int.tryParse(id)`, `storageService.getServerId(id)`, and `storageService.getClientId(id)`.
- **Metadata Key Guard:** Always skip keys starting with `'__meta_'` when iterating domain records.
- **3-Step Smart Merge Protocol (on remote list fetch):**
  1. Purge any local `temp_*` / negative-ID records already mapped to an incoming server ID in `id_map_box`.
  2. Delete stale synced records (`isSynced == true`) missing from the authoritative server snapshot while **strictly preserving** unsynced local mutations (`isSynced == false`).
  3. Upsert incoming server records without clobbering unsynced local edits or local-only device fields.

#### Remote Data Source
- Inject `Dio` via `ApiClient`.
- Unwrap responses defensively using `ApiResponse<T>` (`lib/core/models/api_response.dart`) and `PaginatedResult<T>` (`lib/core/models/paginated_result.dart`) across both `camelCase` and `PascalCase` JSON keys.
- Wrap every `catch (DioException e)` with `DioErrorParser.parse(e)` (`lib/core/utils/dio_error_parser.dart`) so typed `ServerException` / `AuthException` / `NetworkException` messages are consistent.
- Clamp client `pageSize` to the backend's `maxPageSize` limit whenever paginated endpoints enforce a ceiling.

#### Repository ("Traffic Cop")
- **Dart Covariant List Reification:** Always return `Right(List<Entity>.unmodifiable(models))` so Dart never throws runtime covariance errors when callers iterate `List<Entity>` backed by `List<Model>`.
- **0ms `getCached*()` & `getCachedSync()`:** Read straight from `localDataSource` with zero network checks.
- **Rule 10 Fetch-Once-Per-Session Hydration:**
  - Track hydrated scopes in memory prefixed by active user/tenant: `'${storageService.activeUserId}::$scopeKey'` (separate sets for categories, lists, and detail pages `_hydratedDetailKeys`). Register `resetHydration` with `SessionManager.registerHydrationReset(...)`.
  - **Synchronous In-Flight Deduplication:** Assign `_inFlightGet = future;` synchronously *before* the first `await` so concurrent callers (including `forceRefresh: true`) share one HTTP request. Clear in `whenComplete`.
  - **Cross-User Abort Guard:** Capture `final userId = storageService.activeUserId;` before every `await`; if `storageService.activeUserId != userId` after the `await`, discard the stale response immediately without writing to Hive.
  - Pass `forceRefresh: false` on `LoadMore` pagination and empty search-clear resets so clearing a search box restores cached results at 0ms without unnecessary GET storms.
- **Cross-Screen Sync Law:** Broadcast mutations via lightweight in-memory repository `StreamController.broadcast()` streams (`deletedIds`, `updatedItems`) rather than triggering full list reloads from Hive `box.watch()` (which fires on every hydration write).
- **Mutation Protocols:**
  - `[IF: OFFLINE_FIRST_OUTBOX_ENABLED]`
    - **Model A (Full Offline-First Outbox):** Generate client temp ID (`OFFLINE_ID_STRATEGY`), persist optimistic model (`isSynced: false`), store pre-mutation snapshot receipt for dead-letter rollback, enqueue `PendingMutation` in `mutationsBox`, trigger `syncService.processQueue()` if authenticated, and return `Right(optimisticEntity)` at 0ms. For deletes of unsynced temp items, purge the ghost record and cancel its pending `POST` cleanly. When a mutation affects shared cross-module totals (e.g., wallet balance, inventory stock), apply a 0ms local write-through ("Single Brain") to keep related views consistent before server reconciliation.
    - **Model B (Hybrid SWR Reads + Server-Authoritative Writes):** Use for social/multi-user/streaming/server-invariant endpoints where client temp IDs cannot be trusted; render cache at 0ms, send writes directly to server, and patch Hive + BLoC state in-place on `2xx`.
  - `[IF: !OFFLINE_FIRST_OUTBOX_ENABLED]`
    - **Online-First / SWR Read-Cache Protocol:** Render local Hive cache immediately at 0ms and revalidate via Rule 10 hydration. Dispatch all Create/Update/Delete mutations directly to the remote API with localized per-row optimistic locks, patch the local Hive cache in-place on `2xx`, and emit repository change streams (zero `tempId` or `PendingMutation` machinery).

#### Canonical `RepositoryImpl` Reference (0ms Cache + Rule 10 Hydration)

```dart
class ItemRepositoryImpl
    implements IItemRepository, SyncCachedRepository<Item> {
  final IItemRemoteDataSource remoteDataSource;
  final IItemLocalDataSource localDataSource;
  final INetworkInfo networkInfo;
  final StorageService storageService;
  final SyncService? syncService; // [IF: OFFLINE_FIRST_OUTBOX_ENABLED]

  final Set<String> _hydratedKeys = <String>{};
  Future<Either<Failure, List<Item>>>? _inFlightGet;

  ItemRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
    required this.storageService,
    this.syncService,
  });

  @override
  void resetHydration() => _hydratedKeys.clear();

  @override
  SyncCacheSnapshot<Item>? getCachedSync() => readSyncCacheSnapshot<Item>(
    isReady: () => isScopedBoxReadySync(
      storageService,
      () => storageService.getUserBox('items_box'),
    ),
    isHydrated: () => safeIsBoxHydrated(storageService, 'items_box'),
    readItems: () => List<Item>.unmodifiable(localDataSource.getCachedSync()),
  );

  @override
  Future<Either<Failure, List<Item>>> getCachedItems() async {
    try {
      final cached = await localDataSource.getCachedItems();
      return Right(List<Item>.unmodifiable(cached));
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, List<Item>>> getItems({bool forceRefresh = false}) {
    final requestUserId = storageService.activeUserId;
    final hydratedKey = '$requestUserId::items';

    // [IF: GUEST_MODE_ENABLED] Guests always read 100% offline from *_box_guest.
    if (requestUserId == 'guest') return getCachedItems();

    if (!forceRefresh && _hydratedKeys.contains(hydratedKey)) {
      return getCachedItems();
    }

    // Synchronous in-flight deduplication (shared even when forceRefresh is true).
    if (_inFlightGet != null) return _inFlightGet!;

    final future = _fetchAndMergeItems(requestUserId, hydratedKey);
    _inFlightGet = future;
    return future;
  }

  Future<Either<Failure, List<Item>>> _fetchAndMergeItems(
    String requestUserId,
    String hydratedKey,
  ) async {
    try {
      if (!await networkInfo.isConnected) return getCachedItems();
      final remoteModels = await remoteDataSource.getItems();
      if (storageService.activeUserId != requestUserId) {
        return const Right(<Item>[]);
      }
      final merged = await localDataSource.smartMergeItems(remoteModels);
      _hydratedKeys.add(hydratedKey);
      return Right(List<Item>.unmodifiable(merged));
    } on ServerException catch (e) {
      final fallback = await localDataSource.getCachedItems();
      if (fallback.isNotEmpty) {
        _hydratedKeys.add(hydratedKey);
        return Right(List<Item>.unmodifiable(fallback));
      }
      return Left(ServerFailure(e.message, e.errorCode, e.statusCode));
    } finally {
      _inFlightGet = null;
    }
  }
}
```

### 4.3 Presentation Layer Rules

- **Zero-Flash Seeding & Cold-Boot Guard:** Seed `Loaded` state synchronously via `SyncCacheSnapshot<T>` in `super(...)` when cached data exists. Empty broadcast stream emissions MUST NEVER overwrite `Initial`/`Loading` before the first fetch settles; an authoritative empty `Right([])` resolves to `Loaded([])`; cold-boot errors render `EmptyStateIndicator` with a retry callback.
- **Request-Epoch Guards (`_loadSeq` / `_searchEpoch`):** Increment an integer sequence counter on every new load/search event and discard any async response whose captured sequence no longer matches the latest counter. On HTTP `429`, emit a non-blocking `actionWarning` while preserving visible list items.
- **Action Feedback Without Losing List State:** Carry `actionMessage` / `actionError` + `actionTimestamp` (or `ActionSuccess extends Loaded`) so toasts fire via `BlocListener` -> `SnackBarUtils` without blanking the list.
- **0ms Per-Row Optimistic Locks:** Track `Set<String> updatingIds` / `deletingIds` in state and wrap busy rows in `AnimatedOpacity(opacity: isBusy ? 0.55 : 1.0)` + `IgnorePointer(ignoring: isBusy)` with rollback on failure — never replace entire rows with disruptive spinners.
- **Responsive 3-Layout Screens:**
  - Delegate layout selection to `AdaptiveLayoutManager` (`lib/core/layout_manager/adaptive_layout_manager.dart`), which evaluates **`MediaQuery.sizeOf(context).width`** (NOT inner `LayoutBuilder` `constraints.maxWidth`, which breaks inside sidebars/split panes).
  - Wrap pushed sub-screens in `FeatureSubScreenShell` (`lib/core/shell/feature_sub_screen_shell.dart`); set `isStandalone: false` when embedded inside `MainAppShell`. **Zero raw `Scaffold` or `AppBar` inside `lib/features/`.**
  - Use `AppResponsiveGrid` (`lib/core/widgets/app_responsive_grid.dart`) or dynamic text-scaler heights (`MediaQuery.textScalerOf(context).scale(...)`). **NEVER** hardcode rigid `childAspectRatio` or fixed `mainAxisExtent` on variable-height or expandable accordion cards.
- **Search & Filtering:** Use `AppSearchBar` (`lib/core/widgets/app_search_bar.dart`) + `SearchDebouncer` (`lib/core/utils/search_debouncer.dart`): 450ms / `minLength: 2` for remote search, 250–300ms / `minLength: 0` for local cache filtering, and 0ms instant emit on clear (`""`). Pair search + filter dropdown side-by-side on mobile and use horizontal filter chips on tablet/desktop. Sort newest-to-oldest with unsynced (`isSynced == false`) items pinned at top when offline outbox is enabled.

#### Canonical `material_ui` Screen Orchestrator Reference

```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/empty_state_indicator.dart';

class ItemsScreen extends StatelessWidget {
  final bool isStandalone; // Pass `false` when mounted inside MainAppShell.

  const ItemsScreen({super.key, this.isStandalone = true});

  @override
  Widget build(BuildContext context) {
    // [IF: GUEST_MODE_ENABLED] Wrap in GuestFeatureGuard / GuestLockedView if account-only.
    return BlocProvider(
      create: (_) => sl<ItemsBloc>()..add(const LoadItemsEvent()),
      child: _ItemsView(isStandalone: isStandalone),
    );
  }
}

class _ItemsView extends StatelessWidget {
  final bool isStandalone;

  const _ItemsView({required this.isStandalone});

  @override
  Widget build(BuildContext context) {
    return FeatureSubScreenShell(
      isStandalone: isStandalone,
      title: context.l10n.appName,
      body: BlocConsumer<ItemsBloc, ItemsState>(
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state is ItemsLoaded && state.actionError != null) {
            SnackBarUtils.showError(context, state.actionError!);
          } else if (state is ItemsLoaded && state.actionMessage != null) {
            SnackBarUtils.showSuccess(context, state.actionMessage!);
          }
        },
        builder: (context, state) {
          if (state is ItemsInitial || state is ItemsLoading) {
            return const ItemsSkeleton();
          }
          if (state is ItemsError) {
            return EmptyStateIndicator(
              message: state.message,
              actionText: context.l10n.retry,
              onAction: () => context.read<ItemsBloc>().add(
                const LoadItemsEvent(forceRefresh: true),
              ),
            );
          }
          final loaded = state as ItemsLoaded;
          return AppRefreshIndicator(
            onRefresh: () async => context.read<ItemsBloc>().add(
              const LoadItemsEvent(forceRefresh: true),
            ),
            child: AdaptiveLayoutManager(
              mobileLayout: (_) => ItemsMobileLayout(state: loaded),
              tabletLayout: (_) => ItemsTabletLayout(state: loaded),
              desktopLayout: (_) => ItemsDesktopLayout(state: loaded),
            ),
          );
        },
      ),
    );
  }
}
```

---

## Section 5: Offline-First Outbox Engine & 12 Canonical Queue Integrity Rules (`[IF: OFFLINE_FIRST_OUTBOX_ENABLED]`)

Every offline mutation flowing through `StorageService` (`lib/core/services/storage_service.dart`), `PendingMutation` (`lib/core/sync/pending_mutation.dart`), and `SyncService` (`lib/core/sync/sync_service.dart`) MUST obey all **12 Canonical Queue Integrity Rules**:

1. **Monotonic Auto-Increment Integer Keys:** Enqueue mutations via `Box.add()` (integer keys) — NEVER UUID string keys (Hive string keys iterate lexicographically, breaking FIFO order).
2. **Sorted-Key FIFO Selection:** Always read/evict head entries via `storageService.peekOldestMutation()` and `storageService.removeMutationAt(key)` — NEVER positional `getAt(0)`/`deleteAt(0)`.
3. **Head Identity Re-Verification:** Capture `headKey` and `mutation.id` before network dispatch; re-verify under lock that `headKey` still holds `mutation.id` before deleting or updating.
4. **Single Non-Reentrant Queue Lock:** Serialize queue reads/writes under one shared `AsyncLock` (`synchronizedMutationQueue`). Never invoke a locked public method from inside an already-locked callback (deadlock).
5. **Never Hold Queue Lock Across Network I/O:** Release the queue lock before awaiting `dio.post/put/patch/delete` so new user writes at 0ms never block behind a slow socket.
6. **Sequential Single-Flight Drain:** `SyncService.processQueue()` serializes drain execution inside `_outboxLock` so two concurrent connectivity/lifecycle events never double-dispatch the same head mutation.
7. **Exact Create+Delete Cancellation:** When deleting a locally created unsynced entity, match pending queue entries strictly by exact `tempId` or parsed URL path segments — NEVER `endpoint.endsWith(id)` or `endpoint.contains(id)`.
8. **Exact Dependent Purge:** When cascading a delete to child mutations, match structured JSON fields (`parentId`, `tempId`, parsed path segments) — NEVER raw `rawJson.contains(tempId)`.
9. **In-Place Key Overwrite & Atomic `put`-Before-`delete` Swap:** Update queued mutations in-place via `updateMutationAt(hiveKey, rewrittenJson)` to preserve FIFO position. When reconciling a `tempId -> serverId` swap in a domain box, **ALWAYS `put(serverId, updatedJson)` BEFORE `delete(tempId)`** so reactive UI observers never render a missing-entity frame.
10. **Scope & Box-Open Guard After Every `await`:** Verify `storageService.activeUserId == requestUserId` (and `box.isOpen`) after every `await`; abort immediately if the user/tenant switched mid-flight.
11. **Session Swap + `id_map_box` Consistency:** Persist bidirectional mappings (`temp_<id> -> serverId`, `server_<id> -> tempId`) in `id_map_box` and rewrite queued child endpoints/payloads using structured segment/field replacement rather than blind substring replacement.
12. **Dead-Letter vs. Transient Retry Matrix:**
    - **Dead-Letter (`4xx` excluding `401`, `408`, `429`):** Evict mutation, clean up any temporary upload file, execute symmetric rollback from the pre-mutation snapshot receipt, and emit `SyncErrorEvent` on `syncService.syncErrorStream`.
    - **Auth Pause (`401`):** Set `isPausedForAuth = true` and halt drain until `AuthEventBus.onAuthResumed` triggers `resumeAfterAuth()`.
    - **Transient (`5xx`, timeout, offline, `408`, `429`):** Keep head entry in place, honor `Retry-After` header if present, else schedule bounded exponential backoff (`2s` -> `2m`). For ambiguous `POST` timeouts, attach an `Idempotency-Key` header (using `mutation.id`) so retries never duplicate server records; handle `409 Conflict` cleanly by reconciling server state.

---

## Section 6: Networking, Authentication, Security & Multi-Scope Session Isolation

### 6.1 Dual-Dio `ApiClient` & Interceptor Chain (`lib/core/network/`)

- `ApiClient` (`lib/core/network/api_client.dart`) exposes two distinct `Dio` instances:
  1. **`dio`** (primary API client): `HttpsEnforcementInterceptor` -> `CorrelationIdInterceptor` (`X-Correlation-ID` + persistent `X-Device-Id`) -> `AuthInterceptor` -> `[IF: REMOTE_ENDPOINT_FAILOVER_ENABLED]` `FailoverInterceptor` (never retries non-idempotent `POST` without an idempotency key) -> `HttpLoggingInterceptor`.
  2. **`refreshDio`** (auth-free refresh client): `HttpsEnforcementInterceptor` -> `CorrelationIdInterceptor` -> `HttpLoggingInterceptor`. Prevents recursive 401 refresh deadlocks.
- **Zero Body Logging Law:** `HttpLoggingInterceptor` (`lib/core/network/http_logging_interceptor.dart`) logs 1-line method/path/status/duration strictly in debug mode and **NEVER** prints request bodies, response bodies, cookies, or `Authorization` headers.

### 6.2 Decoupled Token Persistence & `AuthInterceptor` Hardening

- `ITokenStorage` / `SecureTokenStorage` (`lib/core/auth/i_token_storage.dart`) decouples `core/network` and `SessionManager` from `features/auth/`.
- `FlutterSecureStorage` is configured with `AndroidOptions(resetOnError: true)` (prevents permanent Keystore bricking on backup/restore; paired with `StorageService`'s corrupt-box recovery) and `IOSOptions(accessibility: KeychainAccessibility.first_unlock)`. Never use deprecated `encryptedSharedPreferences`.
- `AuthInterceptor` (`lib/core/network/auth_interceptor.dart`) enforces:
  - **Synchronous Single-Flight Refresh:** Concurrent `401`s await one shared `_refreshFuture`.
  - **Monotonic `AuthEventBus.sessionEpoch` Guard:** Stale refresh failures from a previous user session never fire `unauthorized` or wipe the new user's tokens.
  - **Stale-Token Guard:** If another request already rotated the access token while a request was in flight, retry with the fresh token without issuing a duplicate refresh.
  - **`FormData.clone()` Retry Safety:** Multipart uploads clone `FormData` before retrying a `401` so finalized streams never crash.
  - **`429 Retry-After` Cooldown:** Clamps numeric `Retry-After` to `5..60s` (default `15s`) so rate-limited refresh endpoints are never hammered.
  - **Public Endpoint & Business-401 Safety:** Strips `Authorization` headers on `publicEndpoints`; passes through business `401`s (e.g., wrong current password on `/change-password`); supports both `camelCase` and `snake_case` token response keys.
  - **Structured Error-Code Gate Before Hard Logout:** Only clears tokens and fires `AuthEventBus.fireUnauthorized` when the refresh endpoint returns a verified JSON error code (`TOKEN_REVOKED`, `TOKEN_EXPIRED`, `INVALID_TOKEN`, `USER_INACTIVE`, `ACCOUNT_LOCKED`, `AUTH_SESSION_COMPROMISED`). Transient `5xx`, captive-portal HTML, WAF blocks, or network drops NEVER log the user out.

### 6.3 Multi-Scope Session Isolation (`SessionManager`)

- `SessionManager` (`lib/core/services/session_manager.dart`) executes strict **Disk-First** session switching (`switchUserSession(newScopeId)`):
  1. Abort active `SyncService` drain (`syncService?.abortSync()`).
  2. Await all registered async disconnect hooks (`registerDisconnectCallback`, e.g., realtime sockets).
  3. Cancel scheduled local notifications (`notificationService?.cancelAll()`).
  4. Close previous user/tenant Hive boxes **WITHOUT calling `.clear()`** (Strict Non-Destructive Box Preservation) and open the new scope's encrypted boxes (`storageService.switchUser(newScopeId)`).
  5. Invoke all registered `registerHydrationReset` callbacks so in-memory Rule 10 hydration sets reset cleanly.
- **Cold-Boot Token/Box Alignment:** On app startup, if an authenticated token exists, switch `StorageService` into the persisted user/tenant scope before hydrating feature screens.

### 6.4 Environment, Secrets & Native Network Hardening

- **Config Precedence:** Compile-time `--dart-define` (`String.fromEnvironment`) first, `!kReleaseMode` `flutter_dotenv` (`.env`) fallback second, safe default third. **`.env` MUST NEVER be listed in `pubspec.yaml` `assets:` or committed to git.**
- **Android Network Security:** `android/app/src/main/res/xml/network_security_config.xml` enforces HTTPS-only (`cleartextTrafficPermitted="false"`) in release builds, while `android/app/src/debug/res/xml/network_security_config.xml` allows cleartext strictly for `localhost`, `127.0.0.1`, and `10.0.2.2` in debug builds.
- **Android Backup & Release Hardening:** Keep `android:allowBackup="false"` in `AndroidManifest.xml`, R8 `isMinifyEnabled = true` + `isShrinkResources = true` in `android/app/build.gradle.kts`, `-keep class com.ch1b1.<new_app>.**` in `android/app/proguard-rules.pro`, and conditional `android/key.properties` signing.

---

## Section 7: Conditional Domain & Plug-in Protocols

### 7.1 Shell Topology (`SHELL_TOPOLOGY`)

- **`MODE_A_FLOATING_GLASS_ONLY`:** Uses `MainAppShell` (`lib/core/shell/main_app_shell.dart`) with `StatefulShellRoute.indexedStack` and the floating `GlassNavigationBar` (`lib/core/widgets/glass_navigation_bar.dart`) with soft-keyboard auto-retreat and double-swipe / bottom-overscroll collapse.
- **`MODE_B_HYBRID_DESKTOP_SIDEBAR`:** Uses `MainAppShell`'s dual topology — floating `GlassNavigationBar` on `< 1024px` viewports and the permanent desktop sidebar rail (`AppLayout.navigationDrawerWidth`) on `>= 1024px` viewports. Scrollable tab bodies always apply `AppLayout.bottomShellClearance(context)` (110dp + inset on mobile/tablet; 24dp + inset on desktop).

### 7.2 `[IF: GUEST_MODE_ENABLED]`
- Offline `'guest'` Hive partition (`*_box_guest`) opens automatically when unauthenticated.
- Wrap account-only screens in `GuestFeatureGuard` (`lib/core/widgets/guest_feature_guard.dart`, configurable `authRoute`) or render `GuestLockedView` (`lib/core/widgets/guest_locked_view.dart`). Guard button taps with `GuestFeatureGuard.protect(...)`.

### 7.3 `[IF: RBAC_ENABLED]`
- Use generic `RbacGuard<TRole>` (`lib/core/widgets/rbac_guard.dart`) for UI element gating and `RbacGuard.normalizePath(rawPath)` inside `AppRouter.computeRedirect(...)` to defeat path-traversal bypasses (`/admin/../home`, `//admin`, `%2e%2e`).
- Fail closed on missing/unknown roles. *(Optional — create a dynamic `PermissionsService` when backend permission matrices are required.)*

### 7.4 `[IF: BIOMETRIC_LOCK_ENABLED]`
- `AppLockCubit` (`lib/core/auth/app_lock_cubit.dart`) enforces configurable background auto-lock (`lockTimeout`, default `15s`) and a `500ms` OS biometric dialog dismissal grace window so dismissing Face ID / Fingerprint never re-locks immediately.
- Root `FlutterStarterApp` (`lib/app.dart`) overlays `BiometricLockOverlay` (`lib/core/widgets/biometric_lock_overlay.dart`) via `Stack` when `lockState.isLocked == true`.
- Separate 3 error states in UI (`BiometricLockCard`): hardware unavailable, biometrics not enrolled, and user cancelled/failed auth. Keep `FlutterFragmentActivity` in `MainActivity.kt`.

### 7.5 `[IF: LOCAL_NOTIFICATIONS_ENABLED]` & `[IF: FCM_PUSH_ENABLED]`
- **Local Notifications (`NotificationService`):** Initialize timezone DB with UTC fallback, create high-importance Android channel (`<new_app>_high_importance_channel`), request OS notification permissions post-splash (inside `initState` / settings, never blocking `main()`), and clear stale Android launch intents via `MainActivity.kt`'s `clearLaunchNotificationIntent` MethodChannel so rotating/reopening from Recents never replays old taps. Use monochrome drawable icons for Android `smallIcon` and full-color bitmaps for `largeIcon`.
- **FCM Push (`FcmPushService`):** Uses top-level `@pragma('vm:entry-point')` background handler, avoids `dart:io`, and degrades cleanly into a no-op when native Firebase config files are absent or on unsupported desktop platforms.

### 7.6 `[IF: MULTIPART_MEDIA_UPLOAD_ENABLED]`
- Pre-validate every picked `XFile` via `MediaFileValidator` (`lib/core/utils/media_file_validator.dart`, magic-byte header verification + size caps in `MediaLimits`) and `VideoDurationReader` (`lib/core/utils/video_duration_reader.dart`, pure-Dart MP4/MOV/WebM parser).
- Build and dispatch uploads via `MultipartUploadHelper` (`lib/core/network/optional/multipart_upload_helper.dart`, zero `dart:io`).
- When paired with `OFFLINE_FIRST_OUTBOX_ENABLED`, copy queued files out of volatile OS temp cache into persistent `<appDocuments>/app_assets/$scopeId/` and delete them only after `SyncService` confirms `2xx` or dead-letter eviction.

### 7.7 `[IF: REMOTE_ENDPOINT_FAILOVER_ENABLED]`
- Configure `RemoteEndpointConfig` in `injection_container.dart` with your HTTPS bootstrap manifest URL and fallback production URL.
- `RemoteEndpointService` (`lib/core/services/optional/remote_endpoint_service.dart`) enforces strict `https://` on all manifest/fallback URLs, caches versioned endpoints in `FlutterSecureStorage`, and probes local dev servers only when `!kReleaseMode`.

### 7.8 `[IF: SOCIAL_AUTH_SSO_ENABLED]`
- Abstract third-party providers (Google / Apple / OAuth2) behind a domain `ISocialAuthProvider` adapter so BLoCs never import SDK classes directly.
- On Android, register OAuth redirect `CallbackActivity` separately from `MainActivity` deep links so OAuth callbacks never collide with GoRouter routes.

### 7.9 `[IF: REALTIME_SOCKET_ENABLED]`
- Route socket JWT acquisition through `ITokenStorage` and single-flight refresh; trigger a delta sync on reconnect; pass `CancelToken` to streaming requests; register disconnect cleanup with `SessionManager.registerDisconnectCallback(...)`.

### 7.10 `[IF: OS_HOME_SCREEN_WIDGETS_ENABLED]`
- Default shared widget storage to `widget_is_authenticated: false` (fail-closed on logout/cold install).
- Declare Android widget action `BroadcastReceiver`s as `android:exported="false"`, debounce widget deep links (1500ms single-push dedup), and sync active theme hex tokens on theme change.

### 7.11 `[IF: DOCUMENT_EXPORT_PDF_ENABLED]`
- Keep PDF builders pure Dart (`presentation/utils/<feature>_pdf_generator.dart`), offload document generation to a background isolate via `compute()`, and hand bytes to `printing` / OS share sheet.

### 7.12 `[IF: GAMIFICATION_ENGINE_ENABLED]`
- Centralize XP/level/streak formulas in pure-Dart `lib/core/gamification/gamification_config.dart` mirroring backend rules 1:1. Always use integer truncation (`seconds ~/ 60`) for time-based rewards — never floating-point rounding drift.

### 7.13 `[IF: TIMER_ANTI_CHEAT_ENABLED]`
- Compute elapsed duration strictly from wall-clock deltas (`DateTime.now().toUtc().difference(startedAtUtc)`) rather than `Timer.periodic` tick counts. Observe lifecycle exclusively via root `AppLifecycleNotifier`, send periodic server heartbeats, and maintain WakeLock cleanly across tab switches.

### 7.14 `[IF: HIERARCHICAL_TREE_OR_MARKDOWN_ENABLED]`
- Guard concurrent tree/note mutations with keyed `AsyncLock` mutexes, maintain `Set<String> visited` cycle guards on all tree traversals, guard live Markdown text controllers against active IME composing ranges (`value.composing.isValid`), and preserve `asset://` / `^tsk_` inline reference interlocks.

---

## Section 8: Unified UI System, Theme Engine, Safe-Space & Verified Widget Catalog

### 8.1 Theme Engine (`lib/core/theme/`)

- **6 Starter Themes (Replace Per App):** `flutter_starter` ships with `AppThemeMode` (`light`, `darkGray`, `dark` [OLED], `obsidianPlum`, `warmEspresso`, `midnightNordic`) + `GlassTheme.fromScheme(...)` (`lib/core/theme/glass_theme.dart`). Replace these starter palettes in Phase 0 while preserving the engine contract.
- **Core Theme Switching:** `ThemeCubit` (`lib/core/theme/theme_cubit.dart`) supports `setTheme`, `followSystemTheme`, `updatePlatformBrightness`, `toggleLightOled`, and `cycleCoreTheme` (cycles Light -> Dark Gray -> OLED -> Light and resets signature palettes). `SegmentedButton` in `AppearanceCard` MUST set `emptySelectionAllowed: true` so selecting a signature palette never throws an assertion error.
- **Native Splash Sync:** `NativeThemeBridge` (`lib/core/theme/native_theme_bridge.dart`) syncs the active theme mode over `com.ch1b1.<new_app>/theme` to `MainActivity.kt` so cold-start Android native splashes match Light/Dark/OLED without white flash.
- **Offline Typography & Spacing:** `AppTypography` (`lib/core/theme/app_typography.dart`) binds bundled `Inter` (EN), `Tajawal` (AR), and `JetBrainsMono` (`tabularFigures()`). `AppSpacing` (`lib/core/theme/app_spacing.dart`) defines all spacing and radius tokens.

### 8.2 Verified Core Widget Catalog (`lib/core/widgets/`)

Every widget below is verified on disk in `flutter_starter`:

| Category | Verified Pre-Installed Files in `lib/core/widgets/` |
| :--- | :--- |
| **Buttons & Actions** | `app_action_button.dart`, `app_floating_action_button.dart`, `swap_theme_icon.dart`, `language_toggle_button.dart` |
| **Inputs & Selection** | `app_text_field.dart`, `app_number_field.dart`, `app_search_bar.dart`, `app_dropdown.dart`, `app_dropdown_field.dart`, `app_selection_modal.dart`, `app_popup_menu.dart`, `segmented_otp_input.dart` |
| **Containers & Layout** | `app_content_card.dart`, `app_collapsible_section.dart`, `app_responsive_grid.dart`, `app_segmented_tabs.dart`, `glass_container.dart`, `glass_navigation_bar.dart` |
| **Dialogs, Sheets & Feedback** | `app_dialog.dart`, `app_editor_sheet.dart`, `processing_dialog.dart`, `empty_state_indicator.dart`, `skeleton_loader.dart`, `app_refresh_indicator.dart`, `app_status_badge.dart`, `app_sync_status_badge.dart`, `language_selection_sheet.dart` |
| **Security & Guards** | `biometric_lock_overlay.dart`, `guest_feature_guard.dart`, `guest_locked_view.dart`, `rbac_guard.dart` |
| **Settings Cards** | `settings/appearance_card.dart`, `settings/biometric_lock_card.dart`, `settings/notifications_preference_card.dart` |

> **Optional Helpers — Create When Needed by a Feature:** The following helpers are NOT pre-installed in `flutter_starter`; create them cleanly under `lib/core/widgets/` or `lib/core/utils/` only if a project requires them: `AppItemCard`, `UiOnlyBadge`, `Breadcrumbs`, `SortUtils`, `CalendarDateKey`.

### 8.3 Strict UI & Widget Bans

1. **Inputs & Numbers:** Ban raw `TextField`/`TextFormField`, ASCII-only `[0-9]`/`\d` regex formatters, and raw `int.parse`/`double.parse` on user input — always use `AppTextField`, `AppNumberField`, and `ArabicNumberUtils`.
2. **Menus & Dropdowns:** Ban raw `PopupMenuButton`, `showMenu`, `DropdownButton`, `DropdownButtonFormField`, and `DropdownMenu` — always use `AppPopupMenu`, `AppDropdown`, and `AppDropdownField`.
3. **Toasts:** Ban raw `ScaffoldMessenger.of(context).showSnackBar(...)` — always use `SnackBarUtils` (`lib/core/utils/snackbar_utils.dart`, root overlay with 600ms dedup) or `AppSnackBar`.
4. **Feature Scaffolds:** Ban raw `Scaffold` and `AppBar` inside `lib/features/` — always use `FeatureSubScreenShell` (with `isStandalone: false` inside `MainAppShell`).
5. **Loaders:** Ban bare `SkeletonLoader()` (collapses to 0px) and full-screen `CircularProgressIndicator`. Keep outer card surfaces/borders outside `SkeletonLoader` and place only inner `SkeletonBone` blocks inside.
6. **Dialogs & Listeners:** `AppDialog` defaults to `autoPop: true` for instant confirmation dismissal. Guard `BlocListener` navigation/toast side effects with `if (ModalRoute.of(context)?.isCurrent != true) return;`.
7. **Images & Avatars:** Render a 0ms colored/initial silhouette stack beneath network images and always set DPR-bounded `cacheWidth`/`cacheHeight` so large remote photos never spike RAM.

### 8.4 Safe-Space & Keyboard Engineering

- **Centralized Clearance (`lib/core/layout_manager/app_layout.dart`):**
  - `AppLayout.bottomShellClearance(context)` — scrollable tabs inside `MainAppShell`.
  - `AppLayout.subScreenBottomClearance(context, hasFab: ...)` — pushed `FeatureSubScreenShell` routes.
  - `AppLayout.bottomSafeClearance(context)` — standalone screens & selection modals.
  - `AppLayout.bottomSheetClearance(context)` — modal bottom sheets with inputs.
- **Bottom Sheet Rules:** Always pass `useRootNavigator: true` and `isScrollControlled: true` (and `useSafeArea: true` when applicable) to `showModalBottomSheet`. **NEVER** nest `SafeArea(bottom: true)` together with `bottomSheetClearance`, and **NEVER** nest an extra `SingleChildScrollView`, unbounded `ListView`, or `Flexible` conflict inside `AppEditorSheet`.
- **IME & Focus Discipline:** Keep `80dp` bottom `scrollPadding` on inputs (`AppTextField`), let `MainAppShell` auto-retreat `GlassNavigationBar` when `viewInsets.bottom > 0`, dismiss focus via `FocusManager.instance.primaryFocus?.unfocus()` before navigation/dialogs, clamp global text scaling (`textScaler.scale(1.0).clamp(0.8, 1.2)` in `lib/app.dart`), and keep Android 13+ predictive back enabled (`android:enableOnBackInvokedCallback="true"`).

---

## Section 9: Localization (i18n & RTL)

- **Configuration (`l10n.yaml`):** `arb-dir: lib/core/l10n`, `template-arb-file: app_en.arb`, `output-dir: lib/core/l10n/generated`, `output-class: AppLocalizations`.
- **Access:** Always use `context.l10n.<key>` via `lib/core/l10n/l10n_extension.dart` (which provides a safe `AppLocalizationsEn` fallback and `appLocalizationsDelegates`). Manage active locale via `LocaleCubit` (`lib/core/l10n/locale_cubit.dart`, `AppLanguage` enum).
- **Directional Layout:** Strictly use `EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`, `BorderDirectional`, and `TextAlign.start`/`end` — NEVER `EdgeInsets.only(left/right)` or `Alignment.centerLeft/Right` for directional UI.
- **Anti-Double-Flip Directional Icons Law:** Material directional icons (`AppIcons.arrowBack`, `AppIcons.chevronRight`, etc.) already declare `matchTextDirection: true`. **NEVER** write manual `Directionality.of(context) == TextDirection.rtl ? left : right` ternaries or wrap directional icons in `Transform.flip`.
- **Unicode LTR Isolates (`\u2066...\u2069`):** Wrap phone numbers, ISO dates, numeric counts, prices, IPs, and reference codes in `\u2066...\u2069` (or `Directionality(textDirection: TextDirection.ltr)`) so Arabic RTL text never scrambles punctuation or minus signs.
- **Short Hotline Dialing Guard:** When launching `tel:` URIs, numbers with `digits.length <= 6` (emergency/short hotlines) MUST be dialed as-is without prepending a country code.
- **Arabic/Persian Numerals & Relative Time:** Normalize all numeric user inputs with `ArabicNumberUtils` (`lib/core/utils/arabic_number_utils.dart`) and format dates/relative times with `DateFormatter` (`lib/core/utils/date_formatter.dart`, custom AR/EN `timeago` messages).

---

## Section 10: System Wiring Checklist (3 Mandatory Touchpoints Per Feature)

Every new feature module MUST complete all 3 wiring steps before it is considered done:

1. **Storage Registration:** Register any feature-owned Hive box via `storageService.registerUserBox('<feature>_box')` before `openUserBoxes(...)` in `injection_container.dart` (so `StorageService` automatically opens/closes it non-destructively across user/tenant switches).
2. **DI Registration (`lib/core/di/injection_container.dart`):** Add under `// --- Register Feature Modules Below ---` in strict 4-step order: Data Sources (`LazySingleton`) -> Repository (`LazySingleton`, plus `SessionManager.registerHydrationReset`) -> Use Cases (`LazySingleton`) -> BLoC/Cubit (`Factory` for screens, `LazySingleton` only for global root state).

```dart
// --- Register Feature Modules Below ---

// 1. Data Sources
sl.registerLazySingleton<IItemRemoteDataSource>(
  () => ItemRemoteDataSourceImpl(dio: sl<ApiClient>().dio),
);
sl.registerLazySingleton<IItemLocalDataSource>(
  () => ItemLocalDataSourceImpl(storageService: sl<StorageService>()),
);

// 2. Repository (+ Rule 10 hydration reset hook)
sl.registerLazySingleton<IItemRepository>(() {
  final repo = ItemRepositoryImpl(
    remoteDataSource: sl<IItemRemoteDataSource>(),
    localDataSource: sl<IItemLocalDataSource>(),
    networkInfo: sl<INetworkInfo>(),
    storageService: sl<StorageService>(),
    syncService: sl<SyncService>(), // [IF: OFFLINE_FIRST_OUTBOX_ENABLED]
  );
  sl<SessionManager>().registerHydrationReset(repo.resetHydration);
  return repo;
});

// 3. Use Cases
sl.registerLazySingleton(() => GetCachedItemsUseCase(sl<IItemRepository>()));
sl.registerLazySingleton(() => GetItemsUseCase(sl<IItemRepository>()));
sl.registerLazySingleton(() => CreateItemUseCase(sl<IItemRepository>()));
sl.registerLazySingleton(() => UpdateItemUseCase(sl<IItemRepository>()));
sl.registerLazySingleton(() => DeleteItemUseCase(sl<IItemRepository>()));

// 4. BLoC (Factory per screen; use registerLazySingleton strictly for global root state)
sl.registerFactory(
  () => ItemsBloc(
    getCachedItems: sl<GetCachedItemsUseCase>(),
    getItems: sl<GetItemsUseCase>(),
    createItem: sl<CreateItemUseCase>(),
    updateItem: sl<UpdateItemUseCase>(),
    deleteItem: sl<DeleteItemUseCase>(),
  ),
);
```
3. **Route Registration (`lib/core/routing/app_router.dart`):**
   - Primary bottom-nav/sidebar tabs live as `StatefulShellBranch` entries inside `StatefulShellRoute.indexedStack` and navigate via **`.go(...)`**.
   - Secondary detail/editor/sub-screens live as sibling or child `GoRoute`s and navigate via **`.push(...)`** so back navigation preserves shell state.
   - Update `AppRouter.computeRedirect(...)` (with `RbacGuard.normalizePath`), verify `onException` fallback to `AppRouter.homePath`, and wire any notification deep-link routes through `AppRouter.navigateFromNotificationRoute(...)`.

---

## Section 11: Canonical Bootstrap Sequence (`lib/main.dart`, `lib/app.dart` & `tool/main_preview.dart`)

`flutter_starter` enforces a strict, zero-flash, crash-safe boot sequence:

1. **`bootstrapApp({required Widget Function() rootBuilder})` (`lib/main.dart`):**
   - Wraps startup in `runZonedGuarded`.
   - Calls `WidgetsFlutterBinding.ensureInitialized()` and `FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding)`.
   - Installs `installGlobalErrorHandlers()` (logs strictly sanitized `AppLogger.describeError(...)` — NEVER raw exception payloads or tokens).
   - Attaches `const AppBlocObserver()` strictly when `kDebugMode`.
   - Loads `.env` strictly when `!kReleaseMode` (silently ignored if absent).
   - Runs bounded 300ms `_setOptimalDisplayMode()` (Android high refresh rate) and `_initTimezone()` concurrently.
   - Awaits `di.initDependencies()`.
   - Initializes optional plug-ins strictly behind `if (di.sl.isRegistered<...>())` guards (`INotificationService`, `IFcmPushService`, `SyncService`).
   - Calls **`runApp(rootBuilder())` BEFORE `FlutterNativeSplash.remove()`** (inside `finally`), eliminating any custom Flutter splash screen or startup flash.
   - Renders bilingual `BootstrapErrorApp` (AR/EN, secret-free) if fatal startup initialization throws.
2. **Root App (`lib/app.dart` — `FlutterStarterApp`):**
   - Single root `WidgetsBindingObserver` forwarding lifecycle transitions to `AppLifecycleNotifier`, `AppLockCubit`, and `SyncService` (on `resumed`), and OS brightness changes to `ThemeCubit.updatePlatformBrightness(...)`.
   - Consumes pending launch notifications/FCM taps in `addPostFrameCallback`.
   - Provides `ThemeCubit`, `LocaleCubit`, and guarded `AppLockCubit`, applies `AnnotatedRegion<SystemUiOverlayStyle>`, clamps `textScaler` to `0.8..1.2`, passes `appLocalizationsDelegates`, and mounts `BiometricLockOverlay` when locked.
3. **Device Preview (`tool/main_preview.dart`):**
   - Uses `device_preview ^3.0.0`'s engine-abstraction binding API: calls `DevicePreview.enable(enabled: !kReleaseMode)` before `await bootstrapApp(rootBuilder: () => const FlutterStarterApp())`. Run via `flutter run -t tool/main_preview.dart`.

---

## Section 12: Non-Negotiable Architecture Rules & Anti-Patterns

1. **Dumb UI & Covariant List Safety:** Presentation widgets never perform HTTP, Hive, or domain math. Repositories always return `List<T>.unmodifiable(...)`; ban `.firstWhere(..., orElse:)` (use `package:collection`'s `.firstWhereOrNull(...)`).
2. **Fluid Layout & Breakpoints:** Always use `AdaptiveLayoutManager` (`MediaQuery.sizeOf`), cap desktop content at `maxWidth: 1200`, compute dynamic text-scaler heights for cards, never place fixed `mainAxisExtent` on expandable/accordion cards, and never double-flip directional icons.
3. **Keyboard, Sheets & Shells:** Use `AppTextField`/`AppNumberField` (80dp `scrollPadding`), `AppEditorSheet` (`useRootNavigator: true`), and `FeatureSubScreenShell` (zero raw `Scaffold`/`AppBar` in `lib/features/`).
4. **Presentation Utils & DST-Safe Calendar Math:** Put status/color/label mappers in `presentation/utils/<feature>_ui_helper.dart`. For calendar date arithmetic, **ALWAYS use `DateTime(y, m, d + n)`** — **NEVER** `date.add(Duration(days: n))` (breaks on 23-hour/25-hour DST transitions).
5. **0ms Cache, Outbox & Atomic Swaps:** `getCached*()` never awaits connectivity; offline mutations obey all 12 rules in Section 5 including atomic `put(serverId)` BEFORE `delete(tempId)`.
6. **Testing Discipline:** Use `bloc_test` + `mocktail`, import `package:material_ui/material_ui.dart` + `appLocalizationsDelegates`, add `addTearDown(tester.pump)` where async timers/streams settle, use bounded `tester.pump(const Duration(milliseconds: 100))` on shimmer skeletons (never `pumpAndSettle` on infinite animations), and wrap mockable `StorageService` helpers defensively in `try/catch` where needed.
7. **Hive CE JSON-Only:** Strictly `Box<String>` + `_schemaVersion: 1` + `List<dynamic>` key removal + alias purge. Never use `@HiveType` or binary adapters.
8. **Skeletons & 0ms Images:** Keep card borders outside `SkeletonLoader`; use 0ms silhouette placeholders + DPR-bounded `cacheWidth`/`cacheHeight`.
9. **Centralized Clearances:** Always use `AppLayout.bottomShellClearance`, `subScreenBottomClearance`, `bottomSafeClearance`, and `bottomSheetClearance`.
10. **Rule 10 Hydration & Request Epochs:** Account-scoped hydration keys, synchronous in-flight dedup, cross-user abort guards, `_loadSeq`/`_searchEpoch` cancellation, and repository broadcast streams instead of Hive `box.watch()` list reloads.
11. **Root-Overlay Toasts & Optimistic Row Locks:** Use `SnackBarUtils` (never `ScaffoldMessenger`), `AppDialog(autoPop: true)`, and `AnimatedOpacity(0.55)` per-row locks.
12. **Mock Data & Cross-Feature Isolation:** Annotate any temporary mock data with `// TODO: Remove Mock data` (and render a visible debug badge). Features may communicate across feature boundaries **strictly via Domain layer interfaces/entities** — NEVER import another feature's BLoC, Cubit, or DataSource.

---

## Section 13: Testing Standards, Android Toolchain Guards & Verification Gates

### 13.1 Test Directory Mirror

- `test/helpers/pump_app.dart` — `WidgetTester.pumpApp(...)` helper with `appLocalizationsDelegates` and `AppTheme.getThemeData(...)`.
- `test/helpers/mocks.dart` — Shared `mocktail` core mocks (`MockStorageService`, `MockTokenStorage`, `MockDio`, `MockSyncService`, `MockNetworkInfo`, `MockBiometricService`, `MockNotificationService`, `MockFcmPushService`, `MockAppLockCubit`, etc.).
- `test/core/` — Core headless unit & widget tests (storage encryption + Keystore reset recovery, `AuthInterceptor`, `HttpsEnforcementInterceptor`, `CorrelationIdInterceptor`, `ThemeCubit`, `LocaleCubit`, `AppLockCubit`, `ArabicNumberUtils`, `SearchDebouncer`, `AppLogger`, `AppDialog`, `RbacGuard`, `release_hardening_test`).
- `test/features/<feature>/` — Mirror every feature's Data, Domain, and Presentation layers.
- `test/widget_test.dart` — Full app LTR (EN) + RTL (AR) smoke test.

### 13.2 Windows & Flutter 3.50 Test Execution Rules

- **Run `flutter test --no-pub` standalone:** Never execute `flutter test` concurrently with `flutter analyze` on Windows (prevents CPU starvation and flaky timer assertions).
- **Windows-Safe Formatting:** Always run `dart format --output=none --set-exit-if-changed lib test tool` — **NEVER** run `dart format .` (fails on long generated paths under `build/` on Windows).

### 13.3 Android Release Toolchain Guard

- **Verified Baseline:** Gradle `9.5.0`, AGP `9.3.1`, Kotlin `2.4.20`, Java/JVM `17`, `compileSdk = 37`, `desugar_jdk_libs:2.1.4`, R8 `isMinifyEnabled = true` + `isShrinkResources = true`.
- **Canonical Production Release Command:**
  ```powershell
  flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols
  ```
- Never downgrade AGP/Gradle below Flutter `3.50.0` compatibility requirements.

### 13.4 Platform & Integration Verification Matrix Template

Track real verification status honestly in every compiled project instruction file (never mark a row `Verified` without actually running it):

| Target / Integration | Status | Last Verified Date & Notes |
| :--- | :--- | :--- |
| Static Analysis & Format (`flutter analyze`, `dart format`) | `UNVERIFIED` | — |
| Unit & Widget Tests (`flutter test --no-pub`) | `UNVERIFIED` | — |
| Android Debug APK (`flutter build apk --debug`) | `UNVERIFIED` | — |
| Android R8 Release APK (`flutter build apk --release`) | `UNVERIFIED` | — |
| Real Android Release Signing (`android/key.properties`) | `UNVERIFIED` | — |
| iOS / macOS Build & CocoaPods / SPM | `UNVERIFIED` | — |
| Live HTTPS Backend Integration & Token Rotation | `UNVERIFIED` | — |
| OAuth / Push / Native Biometrics on Physical Device | `UNVERIFIED` | — |

### 13.5 10-Point Feature Anti-Regression Gate & 4 Mandatory Verification Gates

Before declaring any feature complete, verify all 10 checks:
1. Zero `material`/`cupertino` legacy imports, zero raw `Scaffold`/`AppBar` inside `lib/features/`, zero `print()` calls.
2. Zero hardcoded UI strings (all keys added to both `app_en.arb` and `app_ar.arb`).
3. Both English (LTR) and Arabic (RTL) render with zero overflow and zero double-flipped icons.
4. All 3 responsive layouts (`mobile`, `tablet`, `desktop`) implemented and tested.
5. Keyboard open/close and bottom sheet clearance verified (`AppLayout.bottomSheetClearance`).
6. Rule 10 hydration + synchronous in-flight dedup + cross-user guard implemented.
7. `DioErrorParser` wraps every remote `catch (DioException)`.
8. Hive box registered in `StorageService`, closed non-destructively on switch, and uses `_schemaVersion: 1` + `List<dynamic>` key purge.
9. Unit tests for Data/Domain/BLoC + widget tests for key states pass.
10. All **4 Mandatory Verification Gates** pass sequentially:
    - Gate 1: `flutter gen-l10n`
    - Gate 2: `dart format --output=none --set-exit-if-changed lib test tool`
    - Gate 3: `flutter analyze` (`No issues found!`)
    - Gate 4: `flutter test --no-pub` (100% passing) + milestone `flutter build apk --debug` / `--release`.

---

## Section 14: Core Utilities Quick Reference

Every utility below is verified on disk in `lib/core/utils/`:

| Verified File Path | Purpose |
| :--- | :--- |
| `lib/core/utils/app_bloc_observer.dart` | Debug-only `BlocObserver` logging state changes and errors via `AppLogger` |
| `lib/core/utils/app_snack_bar.dart` | Styled Liquid Glass toast card widget rendered by `SnackBarUtils` |
| `lib/core/utils/arabic_number_utils.dart` | Eastern Arabic (`٠-٩`), Persian (`۰-۹`), and `٫`/`٬` normalization + safe `tryParseInt` / `tryParseDouble` / phone digit normalization |
| `lib/core/utils/date_formatter.dart` | Locale-aware date/time formatting and relative `timeago` helpers |
| `lib/core/utils/dio_error_parser.dart` | Extracts structured backend error codes/messages from `DioException` (including `AUTH_SESSION_COMPROMISED`) with localized fallbacks |
| `lib/core/utils/field_update.dart` | Explicit `FieldUpdate<T>` wrapper for nullable fields in immutable `copyWith` methods |
| `lib/core/utils/logger.dart` | Debug-gated `AppLogger` (`log`, `warning`, `error`) + secret-redacting `AppLogger.describeError(...)` |
| `lib/core/utils/media_file_validator.dart` | Magic-byte header & file-size validation for images/videos (Plug-in F) |
| `lib/core/utils/search_debouncer.dart` | Configurable search debouncer with `minLength`, duplicate suppression, and 0ms instant clear (`""`) |
| `lib/core/utils/snackbar_utils.dart` | Root-overlay toast dispatcher (`showSuccess`, `showError`, `showWarning`, `showInfo`) with 600ms duplicate suppression |
| `lib/core/utils/video_duration_reader.dart` | Pure-Dart MP4/MOV/WebM container duration parser with zero `video_player` dependency (Plug-in F) |

---

## Section 15: Living Document Protocol — Updating `<ProjectName> Agent Instruction.md` After Every Feature

Keep the compiled `<ProjectName> Agent Instruction.md` accurate as a living single source of truth throughout the entire project lifecycle:

### 15.1 Mandatory User Approval Gate

Whenever a completed feature, bug fix, or milestone introduces a new Hive box, backend API contract quirk, shared core widget/utility, RBAC route, plug-in toggle change, or toolchain fix:
1. The coding agent MUST **NOT** silently edit `<ProjectName> Agent Instruction.md`.
2. At the end of the feature summary, the coding agent MUST list the exact proposed updates (concise bullet list of sections + changes) and ask the user: *"Approve updating `<ProjectName> Agent Instruction.md` with these changes?"*
3. Apply the edits only after explicit user approval.

### 15.2 Post-Feature Maintenance Checklist (In-Place Edits Only — No Duplicate Essays)

- **Feature Modules Registry:** Update the project's Feature Registry table (`Feature | Status | Routes | Hive Boxes | Cross-Feature Dependencies`).
- **Storage, RBAC & Write-Through Hooks:** Document any newly registered Hive boxes, protected RBAC prefixes/roles, or cross-module 0ms write-through side effects.
- **Backend API Quirks & Contracts:** Record concrete backend discoveries (pagination `maxPageSize` caps, error codes, `camelCase`/`PascalCase` quirks, `429` rate limits, optimistic concurrency `RowVersion` / `ETag` headers).
- **Promoted Core Widgets & Utilities:** Add any newly created reusable widget or utility promoted to `lib/core/` to Section 8.2 or Section 14.
- **Platform Verification Matrix & Regression Guards:** Update Section 13.4 whenever a platform/integration transitions from `UNVERIFIED` to `Verified`, and record any subtle regression guard learned during debugging.
