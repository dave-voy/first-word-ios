# FIRST WORD for iPhone (iOS 17+)

> **"Before the world gets your attention, let the Word of God have yours."**

Native **SwiftUI + WidgetKit + SQLite3 (FTS5) + AppIntents** port of **FIRST WORD** (`v1.1.0`, `versionCode 2`), pairing the exact 365-day **One Year Study Guide (NT + OT)** schedule and Sanctuary Green editorial typography for iPhone.

---

## Important Platform & Build Notes

1. **No `.apk` on iOS / Requires macOS + Xcode for `.ipa`:**
   - Android `.apk` packages do not execute on iOS. Installing on iPhone requires an **`.ipa`** compiled and signed against Apple's iOS SDK using **Xcode on macOS** (or a macOS CI runner such as `.github/workflows/ios-ci.yml`).
   - Because this codebase was authored inside a Linux VM without `xcodebuild` or Apple's iOS SDK, Swift source compilation and iOS Simulator testing were **not** run on Linux and must be built via Xcode on macOS or GitHub Actions `macos-15`.
2. **iOS Lock-Screen Behavior vs. Android:**
   - **Lock-Screen Widgets (`WidgetKit`):** Native `.accessoryRectangular`, `.accessoryInline`, and `.accessoryCircular` widgets display Day Number, NT + OT reading references, and daily completion progress directly on the iPhone Lock Screen, plus interactive Home Screen checkboxes (`ToggleTodayPassageIntent`).
   - **Lock-Screen Notifications (`UNUserNotificationCenter`):** Schedules offline local daily notifications (`UNCalendarNotificationTrigger`) showing the paired NT + OT summary and lead verse excerpt.
   - **Dynamic Lock-Screen Wallpaper:** Because iOS provides no public API for apps to overwrite the user's wallpaper directly, **Wallpaper Studio** renders 6 custom iPhone-sized themes via `CoreGraphics`, saves PNGs to Photos, and exposes `GenerateTodayWallpaperIntent` directly to **Apple Shortcuts** so users can run a daily *Time of Day* Personal Automation to update their Lock Screen automatically.

---

## Verified Data & Assets (Pre-Validated on Linux)

- **`FirstWord/Resources/FirstWordBible.sqlite`** (`17.69 MB`):
  - Built deterministically from the SHA-256 verified bundled `bsb.fwbib` (`Berean Standard Bible`, CC0) and `kjv.fwbib` (`King James Version 1769`).
  - Contains all **66 books**, **1,189 chapters**, **31,102 verses per translation** (`62,204` total verses), and indexed **SQLite FTS5** (`verses_fts`).
- **`FirstWord/Resources/study_guide_365.json`**:
  - Exact 365-day Jan–Dec paired New Testament + Old Testament schedule (`730` portions) verified against `FirstWordBible.sqlite` for **100% verse coverage** (`7,957` NT + `23,145` OT = `31,102` verses, 0 missing, 0 duplicates).
- **`FirstWord/Resources/Fonts/`**: OFL variable TTF fonts (`lora_variable.ttf`, `lora_italic_variable.ttf`, `jakarta_variable.ttf`).
- **`FirstWord/Resources/Assets.xcassets/`**: 1024×1024 rendered Sanctuary Green + Warm Ivory + Muted Gold `AppIcon`, `AccentColor`, and `WidgetBackground`.
- **Schema v2 Backup Compatibility:** `BackupManager.swift` exports/restores `FirstWordBackupPayload` (`schemaVersion = 2`) compatible with Android `v1.1.0` JSON backups.

---

## Building on macOS (Xcode / GitHub Actions)

1. Copy `/home/antigravity/first-word-ios` to a Mac (Xcode 16+) or push to a GitHub repository to trigger `.github/workflows/ios-ci.yml`.
2. Generate `FirstWord.xcodeproj` with [XcodeGen](https://github.com/yonaskolb/XcodeGen):
   ```bash
   brew install xcodegen
   cd first-word-ios
   xcodegen generate
   open FirstWord.xcodeproj
   ```
3. Under **Signing & Capabilities** for both `FirstWord` and `FirstWordWidgetExtension`, select your Apple Developer Team (or Personal Team for local iPhone USB testing) so Xcode provisions App Group `group.com.firstword.app`.
4. Press **`Cmd + U`** to run `FirstWordDomainTests` on iPhone Simulator, or **`Cmd + R`** to run directly on your iPhone (`Product -> Archive` for TestFlight / `.ipa` distribution).
