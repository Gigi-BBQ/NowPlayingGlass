# NowPlayingGlass v1.0

First release. A minimal macOS menu-bar app showing a floating "now playing" widget for **Music** and **Spotify**.

- Requires macOS 14 (Sonoma) or later. Built with Swift 6.0 tools (language mode 5), SwiftUI + AppKit.
- License: GNU GPL v2. Author: Gigi ★.
- Not notarized (ad-hoc signed), so Gatekeeper asks for **Open Anyway** on first launch (see the README).

## Features

### Now playing
- Track info comes from `DistributedNotificationCenter` (`com.apple.Music.playerInfo`, `com.spotify.client.PlaybackStateChanged`), plus an initial AppleScript query at launch.
- Shows artwork, title, and "artist – album". If the line is too long it scrolls as a continuous marquee.
- Artwork: Spotify via the `artwork url` property, Music via `raw data of artwork 1` written to a temporary file.
- The widget appears while a player is playing **or paused**, and hides after a configurable delay once playback stops.
- Only Music and Spotify are supported (no system-wide Now Playing access).

### Controls
- Previous / play-pause / next, sent by AppleScript to the player currently displayed (only if it is running). Buttons use a short spring "bounce" animation.
- Clicking the artwork shows an "expand" hover veil and opens the player app.
- Local keyboard shortcuts: `Space` play/pause, `⌘←` / `⌘→` previous/next, `⌘⇧`+arrows move to the neighbouring corner (and persist it), `⌘H` hide, `⌘,` settings.
- Global shortcut `⌃⌥⌘H` shows/hides the widget from any app (Carbon `RegisterEventHotKey`, registered once at launch).
- The first click is never wasted: the panel accepts first mouse and can become key without activating the app.

### Window and appearance
- Borderless non-activating `NSPanel` in one of the four corners of the main screen, 16 pt margin, slide-in/out animation from the screen edge (optional "above other windows": `.floating` level).
- `constrainFrameRect` is overridden so the widget is not pushed under the menu bar.
- Background: **private CoreGraphics blur** (`CGSSetWindowBackgroundBlurRadius`) plus a tint and a top-left highlight gradient. It stays blurred when the window is unfocused. The Liquid Glass API (`glassEffect`) is deliberately not used.
- Corner radius is 22 % of the size, applied on the host layer (the system blur covers the whole window rectangle).
- If the private symbols cannot be loaded, the tint opacity is forced to at least 0.6 so the widget stays readable.

### Settings (menu bar ♪ > Settings… or `⌘,`)
Saved in `UserDefaults` (key `userSettings.v1`) and applied live. Older/partial saved data is decoded tolerantly.
- **Window:** corner; size (small 120 / medium 160 / large 200 pt); keep above other windows.
- **Background:** blur radius 0–64 (clamped to 1–64 internally, since 0 would disable the blur for good); tint colour; tint opacity 0–100; highlight 0–100; appearance (system / light / dark).
- **Text and animations:** text weight (light / medium / bold, secondary text one step lighter than the title); button bounce on/off; slide speed (fast 0.2 s / normal 0.35 s / slow 0.6 s).
- **Behaviour:** hide delay 0–30 s; launch at login (`SMAppService.mainApp`, enabled on first run, works from the `.app` only).
- **Reset Settings** button, and a credits footer.

Fixed parameters (margin, proportions, marquee speed, the global hotkey…) live in `Sources/NowPlayingGlass/GlassConfig.swift`.

## Architecture

| File | Role |
|---|---|
| `App.swift` | `AppDelegate`, `MenuBarExtra`, launch-at-login |
| `NowPlayingModel.swift`, `Track.swift`, `ScriptRunner.swift` | player state, AppleScript on a serial queue, artwork loading |
| `WidgetWindowController.swift` | panel, corner placement, animations, key handling, hotkey |
| `NowPlayingView.swift`, `MarqueeText.swift` | SwiftUI widget |
| `WindowBlur.swift` | `dlsym` loading of the private blur functions |
| `Settings.swift`, `SettingsView.swift`, `GlassConfig.swift` | settings model, UI, runtime config |
| `HotKey.swift` | global shortcut |

`UserSettings` (Codable) is wrapped by `AppSettings` (`@MainActor ObservableObject`); the controller subscribes to its changes and builds a new `GlassConfig` from them.

## Build and package

```bash
bash make-app.sh              # build/NowPlayingGlass.app (release, ad-hoc signed)
bash make-app.sh --install    # also copy to ~/Applications
bash make-app.sh --run        # also launch it
swift run                     # quick test without the .app bundle
```

Release artefacts (macOS only):

```bash
bash scripts/make-icon.sh                 # Resources/AppIcon.icns + scripts/dmg/VolumeIcon.icns
bash scripts/build-dmg.sh                 # dist/NowPlayingGlass.dmg (styles the window through Finder)
bash scripts/build-dmg-dmgbuild.sh        # same, via dmgbuild (no Finder scripting)
```

- The icon is the SF Symbol `music.note` in `#2C4CED` on a white macOS tile; `make-icon.sh [R G B [fraction]]` can recolour it.
- The DMG window is 600×400 pt with the app and an `Applications` link at (150, 205) and (450, 205). Background: `scripts/dmg/background.png` (1200×800 px, 144 dpi).
- If `build-dmg.sh` produces a DMG without background (Finder scripting is unreliable on recent macOS), use `build-dmg-dmgbuild.sh`, which writes the layout directly and needs internet once to install `dmgbuild` in `build/venv`.

## Known limitations

- The blur relies on a private API: the app cannot go on the Mac App Store, and future macOS versions may change or break it. It has not been validated on every macOS release.
- Only Music and Spotify; no browsers or other players.
- Not notarized: users must approve the app once in *Privacy & Security*.
- Changing the bundle identifier (`io.github.nowplayingglass`) would reset the Automation permissions.
- The DMG background may not display with `build-dmg.sh` on some macOS versions (see above).
