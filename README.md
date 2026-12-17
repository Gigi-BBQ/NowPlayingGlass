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

## Artwork

On hover, the artwork darkens slightly and shows an "expand" symbol. A click opens the active player: Music reveals the current track in the library, Spotify is simply brought to the front (it has no command to show the album).

## Permissions

On the first command (or the first state read), macOS asks for **Automation** permission to control Music, then Spotify. If you refused, or to change it: System Settings > Privacy & Security > Automation.

Because the signature is *ad hoc*, macOS may ask for permission again after each rebuild.
