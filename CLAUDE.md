# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A macOS 13+ menu bar app (Swift Package, no Xcode project) that shows a Bluetooth headset's battery level. It runs as an `LSUIElement` accessory app (no Dock icon), makes no network connections and needs no Bluetooth permission.

## Commands

```bash
scripts/test.sh       # run unit tests (works with Xcode or only Command Line Tools)
scripts/build-app.sh  # universal (arm64 + x86_64) dist/BatteryLevelIcon.app, ad hoc signed
scripts/make-dmg.sh   # build-app.sh + dist/BatteryLevelIcon-<version>.dmg
```

- Single test: `swift test --filter HeadsetTests/readsNameAndLevel` (`scripts/test.sh` doesn't forward arguments). With only the Command Line Tools, add the `--disable-xctest -Xswiftc -F ...` flags from `scripts/test.sh`, because the Command Line Tools don't put Swift Testing on the search path.
- Tests use **Swift Testing** (`import Testing`, `@Suite`/`@Test`), not XCTest.
- `swift run BatteryLevelIcon --print` prints the current status once (useful for checking the reader without the UI).
- After changing the icon, regenerate the README image: `swift run BatteryLevelIcon --export-preview docs/menu-bar.png`.
- `SIGN_IDENTITY` env var signs with a Developer ID instead of ad hoc.
- The app version comes from `CFBundleShortVersionString` in `Resources/Info.plist` (the DMG name reads it).
- CI (`.github/workflows/ci.yml`, macos-15) runs `scripts/test.sh` then `scripts/make-dmg.sh`.

## Architecture

Two targets, split so the logic is testable without AppKit:

- **`BatteryCore`** (library, tested by `BatteryCoreTests`)
  - `AccessoryBatteryReader` reads accessory power sources via `IOPSCopyPowerSourcesByType(4)` — the same data as `pmset -g accps`. This function is **private API**, resolved at run time with `dlopen`/`dlsym`; if missing, the reader returns no headset instead of crashing. Keep it that way.
  - `Headset.init?(powerSource:)` parses one power-source dictionary (only `Accessory Category == "Headphone"`, present, with valid capacities); `Headset.select(from:)` picks the first headset and, when several entries share its name (left/right earbuds), the lowest level.
  - `BatteryStatus` (`.connected` / `.disconnected`) owns all display text (`title`, `summary`) and the low threshold (≤ 20%).
  - `LowBatteryAlert` decides when to notify: once when the level reaches the threshold, re-armed by charging above it, reconnecting or changing the threshold.
  - `AccessoryBatteryMonitor` fires `onChange` on the main queue from Darwin `notify` notifications (`com.apple.system.accpowersources.*`) plus a 60 s fallback timer.
- **`BatteryLevelIcon`** (executable, AppKit, `@MainActor`)
  - `Main` dispatches CLI flags (`--print`, `--export-app-icon <dir>`, `--export-preview <file>`) or starts the app.
  - `AppDelegate` owns the status item and menu; `refresh()` re-reads status on monitor events, wake from sleep and menu open, and only updates the UI (and feeds `LowBatteryAlert`) when the status changed.
  - `HeadphonesIcon` draws the menu bar image; `AssetExporter` renders the app icon (used by `build-app.sh` via `--export-app-icon` + `iconutil`, so there is no checked-in `.icns`) and the README preview.
  - `LowBatteryNotifier` stores the alert threshold in `UserDefaults` (`lowBatteryAlertThreshold`, 0 = off) and posts via `UNUserNotificationCenter`, which it skips when there's no bundle identifier (e.g. `swift run`) because it would crash.
  - `LoginItem` wraps `SMAppService.mainApp` for "Open at Login".

The build script builds each architecture separately and `lipo`s them, because a combined multi-arch `swift build` requires full Xcode.
