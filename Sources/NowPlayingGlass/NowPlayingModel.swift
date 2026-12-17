import AppKit
import Combine

enum PlayerCommand {
    case previous, playPause, next

    var script: String {
        switch self {
        case .previous: return "previous track"
        case .playPause: return "playpause"
        case .next: return "next track"
        }
    }
}

/// Command sent to the player; used to trigger the button animation (click or shortcut).
struct CommandPulse: Equatable {
    let command: PlayerCommand
    let id: Int
}

/// Reads the state of Music and Spotify (distributed notifications + an initial AppleScript query),
/// exposes the active track and sends commands to the player.
@MainActor
final class NowPlayingModel: ObservableObject {
    @Published private(set) var info: NowPlayingInfo?
    @Published private(set) var artwork: NSImage?
    @Published private(set) var commandPulse: CommandPulse?
    private var pulseCounter = 0

    private var states: [PlayerApp: (info: NowPlayingInfo, stamp: Date)] = [:]
    private var artworkKey: String?
    private var observers: [NSObjectProtocol] = []

    // MARK: Startup

    func start() {
        let center = DistributedNotificationCenter.default()

        observers.append(center.addObserver(
            forName: Notification.Name("com.apple.Music.playerInfo"), object: nil, queue: .main
        ) { [weak self] note in
            MainActor.assumeIsolated { self?.handle(note.userInfo, source: .music) }
        })

        observers.append(center.addObserver(
            forName: Notification.Name("com.spotify.client.PlaybackStateChanged"), object: nil, queue: .main
        ) { [weak self] note in
            MainActor.assumeIsolated { self?.handle(note.userInfo, source: .spotify) }
        })

        // When a player quits, forget its state.
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            let id = app?.bundleIdentifier
            MainActor.assumeIsolated {
                guard let id, let player = PlayerApp(rawValue: id) else { return }
                self?.states[player] = nil
                self?.recompute()
            }
        })

        // No notification arrives until the track changes: query the initial state.
        for player in [PlayerApp.music, .spotify] where player.isRunning {
            queryInitialState(of: player)
        }
    }

    // MARK: Notifications

    private func handle(_ userInfo: [AnyHashable: Any]?, source: PlayerApp) {
        guard let userInfo else { return }
        let stateString = (userInfo["Player State"] as? String ?? "").lowercased()
        let state: PlaybackState
        switch stateString {
        case "playing": state = .playing
        case "paused": state = .paused
        default: state = .stopped
        }
        let title = userInfo["Name"] as? String ?? ""
        let artist = userInfo["Artist"] as? String ?? ""
        let album = userInfo["Album"] as? String ?? ""
        update(NowPlayingInfo(
            source: source, state: state, title: title, artist: artist, album: album,
            trackID: "\(title)|\(artist)|\(album)"
        ))
    }

    private func queryInitialState(of player: PlayerApp) {
        let script = """
        tell application "\(player.appName)"
            try
                set s to player state as text
                if s is "stopped" then return {s}
                set t to current track
                return {s, name of t, artist of t, album of t}
            on error
                return {"stopped"}
            end try
        end tell
        """
        ScriptRunner.shared.run(script) { [weak self] desc in
            guard let desc, desc.numberOfItems >= 1 else { return }
            let items = (1...desc.numberOfItems).map { desc.atIndex($0)?.stringValue ?? "" }
            let state: PlaybackState
            switch items[0].lowercased() {
            case "playing": state = .playing
            case "paused": state = .paused
            default: state = .stopped
            }
            guard items.count >= 4 else { return }
            MainActor.assumeIsolated {
                self?.update(NowPlayingInfo(
                    source: player, state: state, title: items[1], artist: items[2], album: items[3],
                    trackID: "\(items[1])|\(items[2])|\(items[3])"
                ))
            }
        }
    }

    // MARK: Arbitration between sources

    private func update(_ new: NowPlayingInfo) {
        states[new.source] = (new, Date())
        recompute()
    }

    /// Chosen source: the most recently updated among those playing, otherwise among those paused.
    private func recompute() {
        let active = states.values.filter { $0.info.isActive }
        let playing = active.filter { $0.info.state == .playing }
        let best = (playing.isEmpty ? active : playing).max { $0.stamp < $1.stamp }
        let newInfo = best?.info
        if newInfo != info { info = newInfo }

        let key = newInfo.map { "\($0.source.rawValue)|\($0.trackID)" }
        if key != artworkKey {
            artworkKey = key
            artwork = nil
            if let newInfo { loadArtwork(for: newInfo, key: key!) }
        }
    }

    // MARK: Artwork

    private func loadArtwork(for info: NowPlayingInfo, key: String) {
        switch info.source {
        case .spotify: loadSpotifyArtwork(key: key)
        case .music: loadMusicArtwork(key: key)
        }
    }

    private func loadSpotifyArtwork(key: String) {
        let script = """
        tell application "Spotify"
            try
                return artwork url of current track
            on error
                return ""
            end try
        end tell
        """
        ScriptRunner.shared.run(script) { [weak self] desc in
            guard let urlString = desc?.stringValue, !urlString.isEmpty,
                  let url = URL(string: urlString) else { return }
            Task { @MainActor [weak self] in
                guard let (data, _) = try? await URLSession.shared.data(from: url),
                      let image = NSImage(data: data) else { return }
                self?.applyArtwork(image, key: key)
            }
        }
    }

    private func loadMusicArtwork(key: String) {
        let path = NSTemporaryDirectory() + "nowplayingglass-\(UUID().uuidString).img"
        let script = """
        tell application "Music"
            try
                set d to raw data of artwork 1 of current track
            on error
                return "none"
            end try
        end tell
        try
            set f to open for access (POSIX file "\(path)") with write permission
            set eof f to 0
            write d to f
            close access f
            return "ok"
        on error
            try
                close access (POSIX file "\(path)")
            end try
            return "none"
        end try
        """
        ScriptRunner.shared.run(script) { [weak self] desc in
            defer { try? FileManager.default.removeItem(atPath: path) }
            guard desc?.stringValue == "ok", let image = NSImage(contentsOfFile: path) else { return }
            MainActor.assumeIsolated { self?.applyArtwork(image, key: key) }
        }
    }

    /// Ignores late responses for a track that has already been replaced.
    private func applyArtwork(_ image: NSImage, key: String) {
        guard key == artworkKey else { return }
        artwork = image
    }

    // MARK: Commands

    func send(_ command: PlayerCommand) {
        guard let source = info?.source, source.isRunning else { return }
        pulseCounter += 1
        commandPulse = CommandPulse(command: command, id: pulseCounter)
        ScriptRunner.shared.run("tell application \"\(source.appName)\" to \(command.script)")
    }

    /// Opens the active player. Music: reveals the current track in the library.
    /// Spotify has no command to show the album, so it is simply brought to the front.
    func openPlayer() {
        guard let source = info?.source, source.isRunning else { return }
        switch source {
        case .music:
            ScriptRunner.shared.run("""
            tell application "Music"
                activate
                try
                    reveal current track
                end try
            end tell
            """)
        case .spotify:
            ScriptRunner.shared.run("tell application \"Spotify\" to activate")
        }
    }
}
