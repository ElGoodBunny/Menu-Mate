# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

MenuMate is a Flutter app that helps users determine whether restaurant menu items fit their dietary profile (allergies, diet type, medical rules). The UI and variable names are primarily in **German**.

## Commands

All commands run from the `projects/` directory (this directory).

```bash
flutter pub get        # Install dependencies
flutter run            # Run on connected device/emulator
flutter analyze        # Static analysis / linting
flutter test           # Run all tests
flutter test test/widget_test.dart  # Run a single test file
flutter build apk      # Build Android release APK
flutter build ios      # Build iOS release
```

## Architecture

The app uses a single `ChangeNotifier` (`AppState`) shared via `provider`. There is no routing library — screens are pushed imperatively with `Navigator.push`.

**Data flow:**
1. User edits profile in `ProfileScreen` → `AppState.updateProfile()`
2. User types menu text in `ScanScreen` → `AppState.setMenuText()` → `AppState.runAnalysis()`
3. `runAnalysis()` calls `LlmService.assessMenuText()` which hits the OpenAI API (GPT-4o-mini)
4. Result (`Gerichtsbewertung`) is stored in `AppState` and rendered as a `FitBadge` (LOW/MEDIUM/HIGH)

**Key files:**
- `lib/main.dart` — App entry, theme setup, `ChangeNotifierProvider` root
- `lib/app_state.dart` — All shared state; holds `Nutzerprofil`, `Gerichtsbewertung`, loading/error state, and the `LlmService` instance (with hardcoded API key)
- `lib/models.dart` — `Nutzerprofil` (allergien, diet, medicalRules), `Gerichtsbewertung` (fit, confidence, reasons, warnings), `RestaurantMatch`, `FitLevel` enum
- `lib/services/llm_service.dart` — HTTP POST to OpenAI chat completions; parses JSON response into `Gerichtsbewertung`
- `lib/services/places.dart` — `OsmService` queries the Overpass API (3 fallback endpoints) for nearby restaurants using GPS coordinates
- `lib/screens/nearby_screen.dart` — Requests location permission via `geolocator`, calls `OsmService`, displays results in a `ListView`
- `lib/screens/profile_screen.dart` — Comma-separated text fields for allergies/diet/rules; saves to `AppState`
- `lib/widgets/fit_badge.dart` — Color-coded badge (green/orange/red) showing fit level and confidence %

## Dependencies

| Package | Purpose |
|---|---|
| `provider` | State management (`ChangeNotifier`) |
| `http` | REST calls to OpenAI and Overpass APIs |
| `geolocator` | GPS location for nearby restaurants |
| `google_mlkit_text_recognition` | OCR (installed but not yet wired into `ScanScreen`) |
| `image_picker` | Camera/gallery access (installed, not yet wired) |

## Known Gaps

- `ScanScreen` only supports manual text input; the OCR pipeline (`image_picker` + `google_mlkit_text_recognition`) is installed but not yet connected.
- `RestaurantMatch` model exists but is unused — the nearby screen returns raw `Map<String, dynamic>` instead.
- The OpenAI API key is hardcoded in `lib/app_state.dart`. Move it to a `.env` file or environment variable before deploying.
- Profile changes are in-memory only (no persistence); the app resets to hardcoded defaults on restart.
