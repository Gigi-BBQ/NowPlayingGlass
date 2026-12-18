# NowPlayingGlass

A small floating widget for your Mac that shows what is playing in **Music** or **Spotify**, with previous / play-pause / next buttons. It sits in a corner of your screen, has a blurred glass-like background, and slides away when nothing is playing.

**You need:** a Mac running macOS 14 (Sonoma) or later, and Music or Spotify.

## Install

NowPlayingGlass is built on your own Mac with a few commands.

### 1. Open the Terminal

Press `⌘ Space`, type **Terminal**, press `Enter`.

### 2. Install Apple's developer tools (once)

Paste this and press `Enter`:

```bash
xcode-select --install
```

A window opens: click **Install**, accept, and wait until it says the installation is finished.

Then check that it worked:

```bash
swift --version
```

It must print **Swift version 6.0** or higher. If you get "command not found", or an older version, update macOS in *System Settings > General > Software Update* and run the install command again.

### 3. Download the app

On this page on GitHub, click the green **Code** button, then **Download ZIP**. Open your Downloads folder and double-click the ZIP file to unzip it.

### 4. Build and install

In the Terminal, type `cd` followed by **one space**. Then **drag the unzipped folder** from Finder into the Terminal window: its path appears. Now press `Enter`.

Paste this and press `Enter`:

```bash
bash make-app.sh --install
```

Wait one or two minutes, until you see `✓ installed to ~/Applications/NowPlayingGlass.app`.

### 5. Open it

```bash
open ~/Applications/NowPlayingGlass.app
```

A **♪** icon appears in the menu bar at the top of the screen. The app has no Dock icon and no window: it lives there. It will also start by itself when you log in (you can turn that off in the settings).

### If macOS blocks the app

An app you built yourself normally opens without a warning. If macOS says it "cannot be opened" or "cannot verify" the app:

1. Open the Apple menu **>** **System Settings**, then click **Privacy & Security** in the sidebar.
2. Scroll down to the **Security** section.
3. Click **Open Anyway** next to the message about NowPlayingGlass. (The button only shows for about an hour after you tried to open the app, so try to open it again first if it is missing.)
4. Enter your Mac password, then click **OK**.

### Allow it to control Music and Spotify

The first time the app talks to Music or Spotify, macOS asks for permission to control it. Click **OK**: it is needed for the buttons and the album art. If you clicked "Don't Allow" by mistake, turn it back on in *System Settings > Privacy & Security > Automation*.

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

## Credits and license

Released under the GNU General Public License, version 2 (GPL v2).
