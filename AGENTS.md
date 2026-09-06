## Project Overview

- Typing Farmer Mac is a macOS menu bar farming companion. It listens to keyboard and mouse activity, turns typing into crop growth on a keyboard-shaped farm, and includes harvesting, crop unlocks, tasks, Pomodoro focus sessions, local persistence, and snapshot rendering for UI checks.
- The app is built with Swift Package Manager for macOS 14+. The UI mixes SwiftUI views with AppKit window/status-bar integration, uses CoreGraphics event taps plus Accessibility permission for input monitoring, stores state as Codable JSON under Application Support, and ships PNG art assets in `Sources/TypingFarmerMac/Resources`.
- Main modules: `TypingFarmerCore` for game state and rules, `TypingFarmerMacSupport` for persistence and keyboard layout helpers, `TypingFarmerMac` for the macOS app, plus Swift Testing targets and self-test executables.

## Common Commands

- `make help`: list available Make targets.
- `make build` or `swift build`: build debug binaries.
- `make release`: build release binaries.
- `make test` or `swift test`: run Swift Testing tests.
- `make selftest`: run both core and macOS support self-test executables.
- `make check`: build, run Swift Testing tests, and run both self-test executables.
- `make run`: stage and launch the macOS menu bar app as a local `.app` bundle.
- `make package`: stage and ad-hoc sign `dist/TypingFarmerMac.app` without launching it.
- `make clean`: remove SwiftPM build artifacts.

## Verification

- For normal code changes, run `swift build`, `swift test`, and `make selftest`.
- For macOS SwiftUI visual changes, run:

```bash
swift run TypingFarmerMac --snapshot /tmp/typing-farmer-snapshot.png
sips -g pixelWidth -g pixelHeight /tmp/typing-farmer-snapshot.png
```

- The snapshot renders `FarmGameWindowView` offscreen with deterministic sample state. On Retina displays, the default `1040x680` point render should produce `2080x1360` pixels. Inspect the PNG and confirm the farm background, permission banner when unauthorized, keyboard farm, and crop dock are visible without obvious clipping or overlap. The separate control-panel window is not part of this snapshot.

## Code Notes

- If future work adds or changes important mechanisms, document the reason in code with a short comment.

## Visual Assets

- If the screen is missing visual assets, prefer using Image 2 to generate them instead of drawing unattractive or complex images in code. Keep generated images visually consistent with the whole scene, and avoid letting secondary components overpower the main experience.
