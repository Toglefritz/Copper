# Design Document

## Overview

This design adds an automated test suite and two GitHub Actions workflows to `copper_app`, plus one small production refactor (the Browser_Seam) that makes the code compile on the Dart VM.

Key decisions:

1. **Run tests on the Dart VM, not in Chrome.** `flutter test --coverage` only produces an LCOV report on the VM. Today that is blocked because `authentication_service.dart` imports `package:web` and uses `web.window`, which is undefined on the VM. Because `DatabaseService`, `DesignAnalysisService`, `HomeController`, `SetupController`, and `CopperApp` all import the Authentication_Service, almost the whole app fails to compile under `flutter test`. The Browser_Seam (Requirement 13) removes this blocker.
2. **Inject HTTP with `http.runWithClient`, not by changing service signatures.** The services call top-level `get` and `post` from `package:http`. `runWithClient(body, () => MockClient(...))` from `package:http/testing.dart` swaps the client for everything run inside the zone. This needs no production change and no new package.
3. **Use `SharedPreferences.setMockInitialValues`** for storage, and set `AuthenticationService.cachedToken` directly (it is a public static field) to simulate a signed-in user.
4. **Property-based testing with `kiri_check`** for the parser, model serializers, the date extension, and status-code handling. `glados` was rejected because its latest release (1.1.7, 2023) declares an SDK range below Dart 3.
5. **Coverage gate of 95% on filtered LCOV**, computed by a small shell/awk script in the workflow, so no third-party coverage action is needed.
6. **Separate workflows** (`flutter-analyze.yml`, `flutter-test.yml`) from the deployment workflows, with no secrets and `contents: read` permissions.
7. **Auth_Configuration_Stub** is produced by a checked-in script (`copper_app/tool/ensure_auth_configuration.sh`) that writes the file only when it is absent. Developers and both workflows use the same script.

Facts about the codebase that shape the work:

- The deploy workflow pins Flutter `3.29.0`. The Pinned_Flutter_Version is reused, since the code imports the synthetic `flutter_gen/gen_l10n` package, which newer Flutter releases no longer generate. Verify with the pinned version before assuming a newer one works.
- `KiCadPCBParser.parse` calls `createCloudDocument()` without awaiting it. That triggers `DatabaseService().saveDesign`, which needs a cached token and an HTTP client. Parser tests must run inside `runWithClient` and may leave `cachedToken` null (the failure is caught inside `createCloudDocument`; the test confirms this).
- `AuthenticationService` keeps a static broadcast `StreamController`. `dispose()` closes it permanently, so tests must never call `dispose()`.
- `AuthenticationToken.toJson` puts the `IdToken` object (not a map) under `id_token`, and `fromJson` casts `json['id_token']` to `String`. A toJson/fromJson round trip is therefore not possible for tokens. Tests document this behavior and do not change it.
- `AnalysisController` is made of TODO stubs. Tests cover what exists.

## Architecture

```mermaid
flowchart TD
    subgraph CI[GitHub Actions]
        A[flutter-analyze.yml] --> S[ensure_auth_configuration.sh]
        T[flutter-test.yml] --> S
        T --> C[check_coverage.sh]
    end
    subgraph Tests[copper_app/test]
        H[helpers: fakes, harness, fixtures]
        U[unit tests: parser, models, extensions]
        SV[service tests: auth, db, analysis]
        W[widget tests: screens, components, app shell]
        P[property tests: kiri_check]
    end
    subgraph Lib[copper_app/lib]
        AS[AuthenticationService]
        BS[BrowserSeam interface]
        BW[browser_seam_web.dart]
        BV[browser_seam_stub.dart]
    end
    AS --> BS
    BS -. conditional import: js_interop .-> BW
    BS -. otherwise .-> BV
    SV --> AS
    SV -->|FakeBrowserSeam| BS
    W --> H
    U --> H
    SV --> H
    T -->|flutter test --coverage| Tests
```

### Browser_Seam

New files under `lib/services/authentication/browser/`:

- `browser_seam.dart`: abstract class `BrowserSeam` plus a conditional export that provides `createBrowserSeam()`:

  ```dart
  export 'browser_seam_stub.dart'
      if (dart.library.js_interop) 'browser_seam_web.dart';
  ```

- `browser_seam_web.dart`: the only file allowed to import `package:web`. Holds the current `web.window.open` and `web.window.onMessage` logic moved verbatim from `AuthenticationService._getAuthorizationCode`.
- `browser_seam_stub.dart`: non-web implementation that throws `UnsupportedError` when asked to open a popup.

`AuthenticationService` gains a static `BrowserSeam browserSeam` field, defaulting to `createBrowserSeam()`, which tests overwrite with a fake. All other logic in the service is unchanged.

## Components and Interfaces

### Production changes (the only ones)

```dart
/// Browser operations needed for the OAuth popup flow.
abstract class BrowserSeam {
  /// Opens [url] in a popup and returns a handle used to close it.
  BrowserPopup? openPopup(String url, String name);

  /// Emits the string payload of each window message event.
  Stream<String> get messages;
}

/// A handle to an open popup.
abstract class BrowserPopup {
  void close();
}
```

`AuthenticationService._getAuthorizationCode` becomes: open the popup through the seam, listen to `browserSeam.messages`, parse each message as a `Uri`, complete the `Completer` with the `code` query parameter, and close the popup. The URL, parameters, and PKCE logic are unchanged (Requirement 13.5).

### Test tree (mirrors `lib`, Requirement 1.1)

```
copper_app/
  test/
    helpers/
      fake_browser_seam.dart      # BrowserSeam double with a StreamController
      http_harness.dart           # withMockClient(handler, body) wrapper over runWithClient
      token_factory.dart          # builds signed-looking JWT strings, tokens, and users
      pcb_fixtures.dart           # tiny inline S-expression PCB strings and loader for pcb_examples
      app_harness.dart            # wraps a widget in MaterialApp with l10n delegates and theme
      recording_navigator_observer.dart
    components/...                # buttons, dotted_lines, loaders
    extensions/date_time_extensions_test.dart
    screens/<screen>/..._controller_test.dart, ..._view_test.dart, ..._route_test.dart
    screens/design_overview/components/...
    screens/home/components/pcb_file_picker_test.dart
    services/authentication/..., database/..., design_analysis/..., kicad_parser/...
    copper_app_test.dart
    properties/                   # kiri_check property tests
  tool/
    ensure_auth_configuration.sh
    check_coverage.sh
  coverage_exclusions.md
.github/workflows/
  flutter-analyze.yml
  flutter-test.yml
```

### Test strategy per area

| Area | Approach |
| --- | --- |
| KiCad_Parser and models | Fixture strings and the `copper_example_pcb.kicad_pcb` file in `pcb_examples`. The parser test reads that file by relative path from the repository root (`../pcb_examples/...`) and skips with a clear message if absent. |
| Authentication_Service | `FakeBrowserSeam` delivers a `?code=abc` message. `MockClient` answers the token request. `SharedPreferences.setMockInitialValues` supplies or clears the refresh token. Tokens use a JWT built by `token_factory.dart` with `dart_jsonwebtoken`. |
| Database_Service, Design_Analysis_Service | `MockClient` records requests and returns canned responses. Tests set `AuthenticationService.cachedToken` in `setUp` and reset it in `tearDown`. |
| Screens | Widget tests with `app_harness.dart`. Services reached by controllers (`DatabaseService`, `DesignAnalysisService`) are driven by `MockClient`. Navigation is asserted with `RecordingNavigatorObserver` and finders for the destination route widget. |
| File picking and dropzone | `PlatformFile` objects are built directly. `HomeController.handleDropFile` is tested by assigning a fake `DropzoneViewController` through the existing `dropzoneViewController` setter. The `DropzoneView` platform view itself is a Coverage_Exclusion if it cannot be built in a VM test. |
| Painters | Call `paint` with a `Canvas` from a `PictureRecorder`, and optionally golden-test the schematic. |
| Properties | `kiri_check` with at least 100 iterations per property. |

### GitHub Actions workflows

Both workflows share this shape:

```yaml
name: Flutter Analyze   # or Flutter Test
on:
  push:
    paths:
      - 'copper_app/**'
      - '.github/workflows/flutter-analyze.yml'   # test workflow names its own file
permissions:
  contents: read
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true
jobs:
  analyze:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: copper_app
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.29.0'
          cache: true
      - run: flutter pub get
      - run: flutter gen-l10n
      - run: bash tool/ensure_auth_configuration.sh
      - run: flutter analyze
```

`flutter-test.yml` replaces the last step with `flutter test --coverage`, then `bash tool/check_coverage.sh 95`, then `actions/upload-artifact@v4` for `copper_app/coverage/lcov.info` (with `if: always()` so a failing run still uploads what exists). `push` has no `branches` filter, so it runs for every branch (Requirements 10.1 and 11.1). Neither workflow references `secrets.*` (Requirement 12.1).

`ensure_auth_configuration.sh` writes `lib/services/authentication/models/auth_configuration.dart` with placeholder constants (`clientId = 'test-client-id'`, and so on) only when the file does not exist, so a developer's real file is never overwritten.

`check_coverage.sh <threshold>` reads `coverage/lcov.info`, removes files listed in `coverage_exclusions.md` (the file uses a fixed `- path/to/file.dart: reason` bullet format that the script parses), sums `LF` and `LH` records, prints the percentage, and exits non-zero below the threshold. Files with only generated code (`lib/l10n`, the synthetic `flutter_gen` output) are not under `lib` and so do not appear in the report. Individual lines in covered files may use `// coverage:ignore-line` or `// coverage:ignore-start/end`; each use must be justified in `coverage_exclusions.md`.

## Data Models

No new persisted data. Test-only models:

- **Token fixture**: `AuthTokenFixture { String idTokenJwt; Map<String, dynamic> tokenResponseJson; }` produced by `token_factory.dart`, with claims matching what `IdToken.fromJwt` and `User.fromToken` read.
- **PCB fixture**: Dart string constants of minimal `(kicad_pcb ...)` S-expressions with one layer, one net, one footprint with pads.
- **Coverage exclusion entry**: a markdown bullet `- <path>: <reason>` in `copper_app/coverage_exclusions.md`.

`pubspec.yaml` gains one dev dependency: `kiri_check` (a `^1.4.0` constraint, to be confirmed by `flutter pub get` against the pinned SDK). `http/testing.dart` ships with the existing `http` dependency.

## Error Handling

- **Services**: tests assert exceptions through `expectLater(..., throwsA(isA<Exception>()))` because the services rethrow after logging with `debugPrint`.
- **Parser**: an empty string or text with no root symbol throws `FormatException`. An unmatched `)` makes `stack.removeLast()` throw `StateError`. A missing `)` leaves the structure unclosed, and the parser returns a result for the outermost list that exists. Tests record the actual behavior of each case (Requirement 2.4) without changing the parser.
- **Setup screen**: `DatabaseService().getDesigns()` failures are swallowed and the screen navigates to home with an empty list. A test locks that in (Requirement 6.4).
- **Test isolation**: `tearDown` resets `AuthenticationService.cachedToken`, `AuthenticationService.browserSeam`, and `SharedPreferences` mock values so tests do not leak state through statics.
- **CI**: any non-zero exit from `flutter analyze`, `flutter test`, or `check_coverage.sh` fails the job (Requirements 10.5, 11.5, 9.5).

## Testing Strategy

Unit and widget tests are the primary tool. Property-based tests complement them where a universal statement is cheap to generate.

- **Library**: `kiri_check`, a minimum of 100 iterations per property (set with `PropertyTestConfig` or the library's `maxExamples` option). Each property test carries a comment `Feature: copper_app_tests, Property N: <title>`.
- **Unit and widget tests**: cover the EXAMPLE and EDGE_CASE criteria (parser fixtures, auth flows, request shapes, screen and component rendering, navigation, painters, app shell).
- **Integration**: the CI workflows themselves are verified by running them on a branch. The 95% gate is verified by temporarily raising the threshold once and observing a failure.
- **Smoke checks** (structure, YAML, `.gitignore`, no `package:web` import outside the web seam) are verified by a short script step: `! grep -R "package:web" lib --include='*.dart' | grep -v browser_seam_web.dart`.
- **Web regression for the seam** (Requirements 13.5 and 13.6): `flutter build web --release` must succeed, and one manual sign-in is performed in a browser before merging. The web seam file is a Coverage_Exclusion.
- **Coverage expectations**: the 95% threshold applies to `lib` after exclusions. Expected exclusions: `main.dart` (calls `runApp`), `browser_seam_web.dart`, `browser_seam_stub.dart` if only its `UnsupportedError` throw remains unreached, and any `DropzoneView` platform-view code that cannot run on the VM.

### Coverage by requirement

| Requirement | Design coverage |
| --- | --- |
| 1 | Test tree, helpers, `kiri_check` as dev dependency, `ensure_auth_configuration.sh` |
| 2 | Parser and KiCad model tests, Properties 1 and 2 |
| 3 | Auth service tests with `FakeBrowserSeam`, `MockClient`, mock prefs, Properties 3 and 4 |
| 4 | Analysis service tests, Properties 4 and 5 |
| 5 | Database service tests, Properties 4 and 5 |
| 6 | Controller tests with `MockClient` and navigator observer |
| 7 | Widget tests and painter tests |
| 8 | Extension tests (Property 6), `CopperApp` widget test |
| 9 | `flutter test --coverage`, `check_coverage.sh`, `coverage_exclusions.md`, `.gitignore` entry for `coverage/` |
| 10, 11, 12 | `flutter-analyze.yml`, `flutter-test.yml` |
| 13 | Browser_Seam files and conditional import |

## Correctness Properties

A property is a statement that must hold for all generated inputs. Each property below maps to exactly one `kiri_check` test.

### Property 1: Parser never crashes with an unexpected exception type

*For any* generated string made of parentheses, whitespace, quotes, and bare tokens, `KiCadPCBParser`'s S-expression parsing either returns a design or throws a `FormatException` (never `RangeError`, `TypeError`, or `NoSuchMethodError`), produces no unhandled asynchronous error, and always terminates.

**Validates: Requirements 2.4**

### Property 2: KiCad model JSON round trip

*For any* generated `KiCadPCBLayer`, `KiCadPCBNet`, `KiCadPCBComponent`, or `KiCadPCBDesign`, `fromJson(toJson(x))` produces a value whose own `toJson()` equals `x.toJson()`.

**Validates: Requirements 2.5, 5.2**

### Property 3: Auth token parsing preserves claims

*For any* generated token response containing a JWT `id_token` with random email and name claims, `AuthenticationToken.fromJson` followed by `User.fromToken` yields a `User` whose email and name equal the generated claims, and `refreshToken`, `token`, and `scopes` equal the response fields.

**Validates: Requirements 3.1, 3.7**

### Property 4: Non-200 responses always raise an error

*For any* HTTP status code in 100..599 other than 200, the following throw an exception and emit no authenticated `User`: the sign-in token exchange (`authenticate`), `DesignAnalysisService.analyzePCBDesign`, and `DatabaseService.getDesigns`.

**Validates: Requirements 3.5, 4.3, 5.3**

### Property 5: Analysis response body is returned unchanged

*For any* response body string returned with status 200, `analyzePCBDesign` returns an `AnalysisResponse` whose `responseData` equals the body and whose `prompt` equals the user query.

**Validates: Requirements 4.2, 4.5**

### Property 6: `formattedDateTime` is well formed

*For any* `DateTime`, `formattedDateTime` matches the pattern `YYYY-MM-DD \n HH:MM AM|PM`, its fields equal the zero-padded year, month, day, hour, and minute of the input, and the period is `PM` exactly when `hour >= 12`.

**Validates: Requirements 8.1**
