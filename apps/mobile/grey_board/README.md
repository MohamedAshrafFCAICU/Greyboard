# Greyboard Mobile (`grey_board`)

Flutter mobile client for **Greyboard LMS**, built with Clean Architecture for the existing **FCAI.Greyboard.API** (.NET Clean Architecture backend, `services/api`).

- **Display Name:** `Greyboard`
- **Dart Package:** `grey_board`
- **Native ID (Android & iOS):** `com.fcai.greyboard`
- **Branch:** `Flutter-App`

---

## 1. Tech Stack & Architecture

- **SDK:** Flutter `>=3.50.0`, Dart `^3.14.0`
- **UI System:** Decoupled `material_ui` + `cupertino_ui`, Liquid Glass surfaces (`GlassTheme`), adaptive layouts (`AdaptiveLayoutManager` across mobile `<600px`, tablet `600–1023px`, and landscape tablet `>=1024px`)
- **State, DI & Routing:** `flutter_bloc` (BLoCs for domain flows, Cubits for `ThemeCubit`, `LocaleCubit`, `AppLockCubit`), `get_it` (`sl`), `go_router` (`RbacGuard.normalizePath`, `onException` fallback)
- **Networking:** Dual-Dio `ApiClient` targeting `/api` (`http://10.0.2.2:5112` on Android emulator in debug; `--dart-define=API_BASE_URL=...` in release), `AuthInterceptor` (single-flight token rotation on `/api/auth/refresh-token`, `sessionEpoch`, `FormData.clone()`, `429 Retry-After` cooldown), `HttpsEnforcementInterceptor`, `CorrelationIdInterceptor`, body-free `HttpLoggingInterceptor`, and `DioErrorParser` (dual ASP.NET `List` + `Map` validation parsing with EN/AR localization)
- **3-Tier Offline & Encrypted Storage:** AES-256 encrypted `hive_ce` `Box<String>` JSON storage (`StorageService` + `AsyncLock` + corrupt/key-mismatch recovery), `USER_SCOPED` isolation (`_<userId>`), and `SessionManager.logoutAndWipe()` deleting user boxes and temporary preview files on logout/revocation (zero Guest Mode, zero offline outbox)
- **Theme & Typography:** Greyboard **Light** (`#f5f6f8` canvas, `#ffffff` cards, `#0f1117` ink, `#3b82f6` primary accent) and derived **OLED** (`#000000`) via AppBar toggle, plus Settings-only signature palettes (`Obsidian Plum`, `Warm Espresso`, `Midnight Nordic`) and `NativeThemeBridge` (`com.fcai.greyboard/theme`). Offline bundled fonts: `Inter`, `Tajawal`, `JetBrainsMono`
- **Localization:** English (`en`, LTR) and Arabic (`ar`, RTL) via `flutter gen-l10n` (`lib/core/l10n/generated/`) with `LocalizedFieldResolver` fallback; language selection lives strictly in **Settings**
- **Active Plug-ins:** Biometric App Lock (`local_auth` + `FlutterFragmentActivity`), Local Notifications (`greyboard_high_importance_channel`), FCM Push Hook (no-op safe until Firebase configs are added), Remote Endpoint Failover, and Validated Multipart Media Upload (`MediaLimits` up to `500 MB` video)
- **Native OS Splash:** Configured in `flutter_native_splash.yaml` (`#FFFFFF` / `#000000`), removed right after `runApp()`

---

## 2. Environment & Signing Setup

- **Development Environment:**
  ```powershell
  Copy-Item .env.example .env
  ```
  `.env` is gitignored and loaded strictly in `!kReleaseMode`. Release builds read compile-time `--dart-define` values (`API_BASE_URL`, `REMOTE_MANIFEST_URL`, `GOOGLE_SERVER_CLIENT_ID`, `MICROSOFT_CLIENT_ID`, `MICROSOFT_TENANT_ID`).
- **Android Release Signing:**
  ```powershell
  Copy-Item android\key.properties.example android\key.properties
  ```
  Fill in keystore credentials in `android/key.properties` (gitignored).

---

## 3. Verification & Build Commands

Run all commands inside `apps/mobile/grey_board` (on Windows, run `flutter analyze` and `flutter test --no-pub` sequentially, never concurrently):

```powershell
# 1. Fetch dependencies
flutter pub get

# 2. Generate EN/AR localizations from lib/core/l10n/app_*.arb
flutter gen-l10n

# 3. Verify strict formatting (never run `dart format .`)
dart format --output=none --set-exit-if-changed lib test tool

# 4. Static analysis
flutter analyze

# 5. Unit & widget test suite (standalone)
flutter test --no-pub

# 6. Debug & R8 obfuscated release Android builds
flutter build apk --debug
flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols
```

### Additional Dev Utilities

```powershell
# Regenerate native OS splash screens after updating flutter_native_splash.yaml
dart run flutter_native_splash:create

# Launch DevicePreview entry point
flutter run -t tool/main_preview.dart
```
