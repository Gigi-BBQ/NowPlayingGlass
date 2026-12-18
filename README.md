# NowPlayingGlass

A small floating widget for your Mac that shows what is playing in **Music** or **Spotify**, with previous / play-pause / next buttons. It sits in a corner of your screen on a blurred, glass-like background, and slides away when nothing is playing.

**You need:** a Mac running macOS 14 (Sonoma) or later, and Music or Spotify.

## Install

### 1. Download

Go to the **Releases** page of this project on GitHub and download **NowPlayingGlass.dmg**.

### 2. Put the app in Applications

Double-click the downloaded file. A window opens with the app and an **Applications** folder: **drag the app onto the Applications folder**. Then eject the disk (right-click it in the Finder sidebar, **Eject**).

### 3. Open it (first time only)

Open **Applications** and double-click **NowPlayingGlass**. macOS will probably refuse, saying it cannot verify the app. This is expected: the app is free and not sold through Apple, so Apple has not approved it. To allow it:

- Open the Apple menu, then **System Settings**, then **Privacy & Security** in the sidebar.
- Scroll down to the **Security** section.
- Click **Open Anyway** next to the message about NowPlayingGlass. (The button only shows for about an hour after you tried to open the app: if it is missing, try to open the app again first.)
- Enter your Mac password, then click **OK**.

A **♪** icon appears in the menu bar at the top of the screen. The app has no Dock icon and no window: it lives there. It starts by itself when you log in (you can turn that off in the settings).

### 4. Allow it to control Music and Spotify

The first time the app talks to Music or Spotify, macOS asks for permission. Click **OK**: it is needed for the buttons and the album art. If you clicked "Don't Allow" by mistake, turn it back on in *System Settings > Privacy & Security > Automation*.

## Use it

Play something in Music or Spotify: the widget slides in. It stays while the music is paused, and slides away a few seconds after you stop.

- **Buttons:** previous, play / pause, next.
- **Click the album art:** opens Music or Spotify.
- **Click the ♪ in the menu bar:** show / hide the widget, **Settings…**, or Quit.
- **Settings:** corner of the screen, size, blur, tint, text weight, and more. Changes apply instantly.

Keyboard shortcuts (click the widget once first, except for the last one):

| Shortcut | Action |
|---|---|
| `⌘ ←` / `⌘ →` | previous / next |
| `Space` | play / pause |
| `⌘ ⇧` + arrow | move the widget to another corner |
| `⌘ H` | hide the widget |
| `⌘ ,` | open the settings |
| `⌃ ⌥ ⌘ H` | hide / show the widget, from any app |

## Something not working?

- **The widget doesn't appear:** it only shows while Music or Spotify is playing or paused on a track. Other players (browsers, VLC…) are not supported.
- **The buttons do nothing:** check the Automation permission (see step 4).
- **I hid the widget and can't get it back:** press `⌃ ⌥ ⌘ H`, or use **Show / Hide Widget** in the ♪ menu.
- **There is no "Open Anyway" button:** try to open the app once more, then go back to *Privacy & Security* within the hour.

## Build from source

If you prefer to build the app from the source code, open the Terminal and run:

```bash
xcode-select --install
bash make-app.sh --install
```

This needs Swift 6.0 or later (`swift --version`). Technical details are in [RELEASE.md](RELEASE.md).

## Credits and license

Released under the GNU General Public License, version 2 (GPL v2).
