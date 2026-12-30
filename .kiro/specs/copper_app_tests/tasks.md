# Implementation Plan: copper_app_tests

## Overview

The plan first removes the VM compile blocker with the Browser_Seam, then builds the test foundation, then adds tests by area (services, utilities, widgets, screens, app shell), then adds the coverage gate and the two GitHub Actions workflows. Tests are written in Dart with `flutter_test` and `kiri_check`. All commands run from the `copper_app` directory unless stated.

## Tasks

- [x] 1. Introduce the Browser_Seam
  - [x] 1.1 Create the seam files under `lib/services/authentication/browser/`
    - Add `browser_seam.dart` (abstract `BrowserSeam`, `BrowserPopup`, conditional export of `createBrowserSeam()` on `dart.library.js_interop`)
    - Add `browser_seam_web.dart` with the `window.open` and `onMessage` logic moved verbatim from `AuthenticationService`, and `browser_seam_stub.dart` that throws `UnsupportedError`
    - Add Dartdoc to every declaration
    - _Requirements: 13.1, 13.2, 13.4_
  - [x] 1.2 Refactor `AuthenticationService` to use the seam
    - Add a static `browserSeam` field defaulting to `createBrowserSeam()`
    - Rewrite `_getAuthorizationCode` to use the seam and remove the `package:web` import from the service
    - Keep the authorization URL, PKCE logic, and message handling unchanged
    - _Requirements: 13.1, 13.3, 13.5_
  - [x] 1.3 Verify the refactor
    - Run `bash tool/ensure_auth_configuration.sh` (created in 2.2) if the stub is missing, then `flutter analyze` and `flutter build web --release`
    - Confirm with `grep -R "package:web" lib` that only `browser_seam_web.dart` matches
    - Perform one manual sign-in in a browser with the real configuration
    - _Requirements: 13.1, 13.5, 13.6_
  - [x] 1.4 Remove `dart:js_interop` from the KiCad parser files
    - Delete the redundant `JSArray` conversion blocks (and the `dart:js_interop` import) from `kicad_pcb_parser.dart`, and the equivalent code in `kicad_pcb_design.dart`; behavior for Dart lists is unchanged
    - Confirm both files compile on the Dart VM and `flutter build web --release` still succeeds
    - _Requirements: 1.2, 13.6_

- [x] 2. Build the test foundation
  - [x] 2.1 Update `pubspec.yaml` and `.gitignore`
    - Add `kiri_check` to `dev_dependencies` and run `flutter pub get`
    - Ensure `coverage/` is ignored by `copper_app/.gitignore`
    - _Requirements: 1.4, 9.6_
  - [x] 2.2 Create `tool/ensure_auth_configuration.sh`
    - Write `auth_configuration.dart` with placeholder constants (`clientId`, `tenantId`, `clientSecret`, `redirectUri`) only when the file is absent
    - Document the command in `copper_app/README.md`
    - _Requirements: 1.5, 12.2_
  - [x] 2.3 Create the shared helpers in `test/helpers/`
    - `fake_browser_seam.dart`, `http_harness.dart` (wrapper over `runWithClient` and `MockClient`), `token_factory.dart`, `pcb_fixtures.dart`, `app_harness.dart`, `recording_navigator_observer.dart`
    - _Requirements: 1.2, 1.3, 3.8_
  - [x] 2.4 Make Flutter 3.29.0 available locally
    - Install Flutter 3.29.0 (for example with `fvm` or a separate SDK checkout, without replacing the global install) and use it for all commands in later tasks
    - Verify `flutter pub get`, `flutter gen-l10n`, and `flutter analyze` run, and that `test/helpers/app_harness_test.dart` compiles and passes
    - Record the exact command or `PATH` setup in `copper_app/README.md`
    - _Requirements: 1.2, 10.2_

- [x] 3. Checkpoint: foundation compiles
  - Run `flutter analyze` and `flutter test` with a trivial test per helper; ask the user if questions arise.

- [x] 4. Test the KiCad_Parser and its models
  - [x] 4.1 Write parser tests in `test/services/kicad_parser/kicad_pcb_parser_test.dart`
    - Parse an inline fixture and check layers, nets, components, positions, and pads
    - Parse `pcb_examples/copper_example_pcb.kicad_pcb` and check the design is non-empty
    - Check that an empty string throws `FormatException`, and record the behavior for unmatched `(` and `)`
    - Run inside `runWithClient` so `createCloudDocument` does not reach the network
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 1.2_
  - [x] 4.2 Write model tests for each class in `lib/services/kicad_parser`
    - Cover construction, `fromJson`, `toJson`, equality where defined, and derived values for layer, net, component, component position, component pad, and design
    - Cover `KiCadPCBDesign.createCloudDocument` success and failure paths with `MockClient`
    - _Requirements: 2.5_
  - [x] 4.3 Write property test for Property 1
    - **Property 1: Parser never crashes with an unexpected exception type**
    - **Validates: Requirements 2.4**
  - [x] 4.4 Write property test for Property 2
    - **Property 2: KiCad model JSON round trip**
    - **Validates: Requirements 2.5, 5.2**

- [x] 5. Test the Authentication_Service
  - [x] 5.1 Write model tests for `AuthenticationToken`, `IdToken`, and `User`
    - Cover valid JSON and JWT input, `expires_in` missing, `id_token` as a map, a missing field, a malformed JWT, and the current `toJson` output
    - _Requirements: 3.7_
  - [x] 5.2 Write service tests in `test/services/authentication/authentication_service_test.dart`
    - Sign-in success with `FakeBrowserSeam` and `MockClient`: emits a `User`, caches the token, stores the refresh token
    - Sign-in with a non-200 response throws and emits nothing
    - `initialize` with a stored refresh token (success and failure) and with none
    - `logout` clears the cache, removes the refresh token, and emits `null`
    - Reset `cachedToken`, `browserSeam`, and mock preferences in `tearDown`; never call `dispose()`
    - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.8, 13.3, 13.4_
  - [x] 5.3 Write property test for Property 3
    - **Property 3: Auth token parsing preserves claims**
    - **Validates: Requirements 3.1, 3.7**

- [x] 6. Test the Database_Service and Design_Analysis_Service
  - [x] 6.1 Write `test/services/database/database_service_test.dart`
    - Cover `getDesigns`, `saveDesign`, `updateDescription`, and `deleteDesign` for request shape, success, non-200 responses, and a missing bearer token
    - _Requirements: 5.1, 5.2, 5.3_
  - [x] 6.2 Write `test/services/design_analysis/design_analysis_service_test.dart` and model tests
    - Verify URL, method, headers, and body; a 200 response; a non-200 response; a missing token sends no request
    - Cover `AnalysisResponse` and `PromptContent` construction and `fromKiCadPCBDesign`
    - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5_
  - [x] 6.3 Write property test for Property 4
    - **Property 4: Non-200 responses always raise an error**
    - **Validates: Requirements 3.5, 4.3, 5.3**
  - [x] 6.4 Write property test for Property 5
    - **Property 5: Analysis response body is returned unchanged**
    - **Validates: Requirements 4.2, 4.5**

- [x] 7. Test utilities
  - [x] 7.1 Write `test/extensions/date_time_extensions_test.dart`
    - Cover midnight, noon, 23:59, single-digit fields, and a year below 1000
    - _Requirements: 8.1_
  - [x] 7.2 Write property test for Property 6
    - **Property 6: `formattedDateTime` is well formed**
    - **Validates: Requirements 8.1**

- [x] 8. Checkpoint: services and utilities
  - Run `flutter test --coverage` and confirm that service, parser, and extension files are fully covered; ask the user if questions arise.

- [x] 9. Test reusable components
  - [x] 9.1 Write widget tests for `lib/components`
    - `PrimaryCtaButton` tap callback, dotted box border, dotted divider, dotted line painter, dotted outlined border, `DelayTween`, and `PulsingGridLoader` (pump several frames)
    - Painters are exercised with a `PictureRecorder` canvas
    - _Requirements: 7.2, 7.3, 7.5_
  - [x] 9.2 Write widget tests for the Design Overview components
    - Cover analysis history container, analysis prompt field, components table, PCB information container, project description field, schematic view, and schematic painter
    - Verify callbacks on tap and text entry, and localized strings
    - _Requirements: 7.2, 7.3, 7.4, 7.5_
  - [x] 9.3 Write widget tests for `PcbFilePicker`
    - Cover the file-picker callback with a fake `PlatformFile`, and the drag-and-drop branch where the dropzone view can be built; otherwise record the platform-view code in `coverage_exclusions.md`
    - _Requirements: 7.2, 7.3, 9.4_

- [x] 10. Test screens and the app shell
  - [x] 10.1 Write tests for the onboarding, parsing, and analysis screens
    - Route, controller, and view for each; onboarding sign-in action calls the service with a fake seam; parsing navigates to the design overview after a successful parse; analysis builds its view
    - _Requirements: 6.1, 6.2, 6.3, 7.1, 7.4_
  - [x] 10.2 Write tests for the setup screen
    - Navigates to home with designs on success, and with an empty list when `getDesigns` fails
    - _Requirements: 6.1, 6.3, 6.4, 7.1_
  - [x] 10.3 Write tests for the home screen
    - `handleFileSelected`, `handleDropFile` (valid file, unsupported extension snack bar), `onProjectSelected`, and `onLogout`, with a fake dropzone controller
    - _Requirements: 6.1, 6.2, 6.3, 6.4, 7.1, 7.3_
  - [x] 10.4 Write tests for the design overview screen
    - `onDeleteDesign`, `onProjectDescriptionSave`, `onAnalysisPromptSubmit` (success and failure), `onHistoryItemTap`, and `onHome`, with `MockClient`
    - _Requirements: 6.1, 6.2, 6.3, 6.4, 7.1, 7.3_
  - [x] 10.5 Write tests for `CopperApp`, the theme, and routing
    - Loading state while initialization is pending, onboarding when signed out, setup when signed in, and light and dark `ThemeData` values
    - _Requirements: 8.2, 8.3_

- [x] 11. Checkpoint: all tests pass
  - Run `flutter analyze` and `flutter test --coverage`; ask the user if questions arise.

- [x] 12. Add the coverage gate
  - [x] 12.1 Create `tool/check_coverage.sh` and `coverage_exclusions.md`
    - The script parses `coverage/lcov.info`, removes files listed in `coverage_exclusions.md`, prints the percentage, and exits non-zero below the threshold argument
    - List `main.dart`, `browser_seam_web.dart`, and any other justified exclusions
    - _Requirements: 9.1, 9.3, 9.4, 9.5_
  - [x] 12.2 Close coverage gaps to the threshold
    - Run `bash tool/check_coverage.sh 95`, add tests for uncovered lines, and justify every remaining exclusion
    - _Requirements: 9.2, 9.4_

- [x] 13. Add the GitHub Actions workflows
  - [x] 13.1 Create `.github/workflows/flutter-analyze.yml`
    - Trigger on push with `copper_app/**` and its own file as paths, permissions `contents: read`, concurrency with cancel-in-progress, Flutter `3.29.0`, then `pub get`, `gen-l10n`, the stub script, and `flutter analyze`
    - _Requirements: 10.1, 10.2, 10.3, 10.4, 10.5, 10.6, 12.1, 12.3, 12.4, 12.5_
  - [x] 13.2 Create `.github/workflows/flutter-test.yml`
    - Same setup, then `flutter test --coverage`, `bash tool/check_coverage.sh 95`, and an `actions/upload-artifact` step for `copper_app/coverage/lcov.info`
    - _Requirements: 11.1, 11.2, 11.3, 11.4, 11.5, 11.6, 11.7, 9.5, 12.1, 12.3, 12.4, 12.5_
  - [x] 13.3 Verify the workflows on a branch
    - Push a branch, confirm both runs pass, confirm a deliberately failing test or lint error fails the run, and confirm no `secrets.` reference appears in either file
    - _Requirements: 10.1, 11.1, 12.1_

- [x] 14. Final checkpoint
  - Confirm analyze, tests, coverage gate, and the web build all pass; ask the user if questions arise.

- [x] 15. Fix the defects found by the tests
  - [x] 15.1 Fix the KiCad parser defects
    - Make an unmatched `)` throw `FormatException` instead of `RangeError`, make malformed structure throw `FormatException` instead of `NoSuchMethodError`, and handle the error from the unawaited `createCloudDocument()` call in `KiCadPCBParser.parse`
    - Update the parser tests and Property 1 (and its text in `design.md`) to the new behavior
    - _Requirements: 2.3, 2.4_
  - [x] 15.2 Fix the JSON round-trip defects
    - Make `KiCadPCBLayer` and `KiCadPCBComponent` JSON round-trip (write the layer id, accept the id and the legacy enum name when reading)
    - Make `AuthenticationToken.toJson` and `fromJson` round-trip, and stop `fromJson` throwing `TypeError` when `id_token` is a map
    - Update the model tests and Property 2 to cover layers
    - _Requirements: 2.5, 3.7_
  - [x] 15.3 Fix analysis error handling and the date doc comment
    - Add error handling to `DesignOverviewController.onAnalysisPromptSubmit` (reset `isAnalyzing`, show a localized snack bar)
    - Correct the `formattedDateTime` doc comment to describe the 24-hour behavior
    - Update the design overview tests
    - _Requirements: 6.4_
  - [x] 15.4 Verify the fixes
    - Run `flutter analyze`, `flutter test --coverage`, `bash tool/check_coverage.sh 95`, and `flutter build web --release`
    - _Requirements: 9.2, 10.5, 11.5_

## Notes

- Tasks marked with `*` are optional property-based tests and can be skipped for a faster first pass. Each links to one design property.
- Property tests use `kiri_check` with at least 100 iterations.
- Do not call `AuthenticationService.dispose()` in tests, because it permanently closes the static stream.
- Tests document current behavior (for example, `AuthenticationToken.toJson` output) and do not fix production defects. File separate issues for anything found.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "2.1", "2.2"] },
    { "id": 1, "tasks": ["1.2", "2.3", "1.4", "2.4"] },
    { "id": 2, "tasks": ["1.3", "3"] },
    { "id": 3, "tasks": ["4.1", "4.2", "5.1", "5.2", "6.1", "6.2", "7.1", "9.1", "9.2", "9.3", "10.1", "10.2"] },
    { "id": 4, "tasks": ["4.3", "4.4", "5.3", "6.3", "6.4", "7.2", "8", "10.3", "10.4", "10.5"] },
    { "id": 5, "tasks": ["11", "12.1"] },
    { "id": 6, "tasks": ["12.2", "13.1", "13.2"] },
    { "id": 7, "tasks": ["13.3", "14"] },
    { "id": 8, "tasks": ["15.1", "15.2", "15.3"] },
    { "id": 9, "tasks": ["15.4"] }
  ]
}
```
