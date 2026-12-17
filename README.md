# NowPlayingGlass

A small macOS widget with a blurred, translucent background that shows the current track of **Music** or **Spotify** in a corner of the main screen, with previous / play-pause / next controls.

- Menu bar app only (no Dock icon): the menu lets you show / hide the widget, open the settings and quit.
- Settings live in a dedicated page, apply to the widget live and are saved.

## Requirements

- macOS 14 (Sonoma) or later to run
- Xcode 26 / Swift 6.2 to build (the command line tools are enough)

## Build and run

```bash
chmod +x make-app.sh
./make-app.sh --run        # builds build/NowPlayingGlass.app and launches it
./make-app.sh --install    # also copies the app to ~/Applications
```

For a quick test without a bundle: `swift run` (launch at login and the permission prompt text are not available then).

## Settings

Open them with **Settings…** in the menu bar menu, or with `⌘ ,` while the widget has focus. Every change applies immediately and is saved (UserDefaults). "Reset Settings" restores the defaults.

| Category | Setting | Choices |
|---|---|---|
| Window | Screen corner | top left, top right, bottom left, bottom right |
| | Size | small (120), medium (160), large (200) |
| | Keep above other windows | on / off |
| Background | Blur | slider 0 to 64 (blur radius in points) |
| | Tint | color picker |
| | Tint opacity | slider 0 to 100 |
| | Highlight | slider 0 to 100 |
| | Appearance | system, light, dark |
| Text & Animations | Text weight | light, medium, bold |
| | Button bounce | on / off |
| | Slide speed | fast, normal, slow |
| Behavior | Delay before hiding the widget with no media | 0 to 30 s |
| | Launch at login | on / off (only from the `.app`) |

The text weight applies to the title; "artist – album" and the button icons are always one step below (light: regular / light, medium: semibold / medium, bold: bold / semibold).

The corner can also be changed from the keyboard (see below), and the choice is then saved.

### Fixed parameters, in code

Finer parameters stay in `Sources/NowPlayingGlass/GlassConfig.swift`, "Fixed" section: global shortcut key combination, margin from the edges, corner radius, border, inner padding, proportions of the artwork, fonts and buttons, artwork dimming on hover, scrolling speed of "artist – album", bounce duration.

## Keyboard shortcuts

While the widget has focus (one click on it is enough):

| Shortcut | Action |
|---|---|
| `⌘ ←` / `⌘ →` | previous / next |
| `Space` | play / pause |
| `⌘ ⇧ ↑` `↓` `←` `→` | move the widget to the neighboring corner (north, south, west, east) |
| `⌘ H` | hide the widget (it slides off screen) |
| `⌘ ,` | open the settings |

Global shortcut, from any app:

| Shortcut | Action |
|---|---|
| `⌃ ⌥ ⌘ H` | hide / show the widget |

A hidden widget stays hidden until shown again, even if media is playing (showing it only has an effect when media is active). The same toggle is available in the menu bar menu ("Show / Hide Widget"). The key combination can be changed, or disabled with `nil`, in `GlassConfig.globalToggleHotKey`. The settings have no global shortcut: open them from the menu or with `⌘ ,`.

## Artwork

On hover, the artwork darkens slightly and shows an "expand" symbol. A click opens the active player: Music reveals the current track in the library, Spotify is simply brought to the front (it has no command to show the album).

## Permissions

On the first command (or the first state read), macOS asks for **Automation** permission to control Music, then Spotify. If you refused, or to change it: System Settings > Privacy & Security > Automation.

Because the signature is *ad hoc*, macOS may ask for permission again after each rebuild.

## The background: private blur + tint

The background combines:

- a **background blur** with a continuous radius, applied to the window through `CGSSetWindowBackgroundBlurRadius`, a **private** CoreGraphics API that terminal emulators also use (see `WindowBlur.swift`). The "Blur" slider is the radius in points (0 to 64), with a minimum of 1 applied (0 would permanently disable the blur for the window). Not allowed on the Mac App Store, and its behavior may change with macOS. The functions are loaded at runtime; if they are missing, the app does not crash and simply makes the background more opaque (tint opacity of at least 60) to keep the text readable;
- a **tint** with adjustable opacity, a **highlight** at the top left and a glowing **border**.

The system applies the blur to the whole window rectangle, so the window itself is rounded and fits the widget exactly, with no shadow margin.

## How it works

- **Reading**: distributed notifications `com.apple.Music.playerInfo` and `com.spotify.client.PlaybackStateChanged` (no polling), plus an AppleScript query at startup for the initial state.
- **Commands**: AppleScript (`previous track`, `playpause`, `next track`), sent only to the displayed player and only if it is already running (so it is never launched by mistake).
- **Artwork**: artwork URL for Spotify, raw data through a temporary file for Music; a fallback icon is shown when unavailable.
- **Two active sources**: the most recently updated among those playing is displayed.

## Known limitations

- Only Music and Spotify are supported (no browsers or other players).
- The blur relies on a private API, undocumented by Apple.
- The widget background is neutral: it follows the colors of the desktop wallpaper, not of the artwork.
- The permission prompt text and `SMAppService` only work with the `.app` produced by `make-app.sh`.
- The "link" mouse pointer over the artwork requires macOS 15; on macOS 14 the pointer is left unchanged.

## Credits and license

NowPlayingGlass v1.0, made by Gigi ★

Released under the GNU General Public License, version 2 (GPL v2).
