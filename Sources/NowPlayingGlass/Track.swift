import AppKit

/// Supported players.
enum PlayerApp: String {
    case music = "com.apple.Music"
    case spotify = "com.spotify.client"

    var appName: String {
        switch self {
        case .music: return "Music"
        case .spotify: return "Spotify"
        }
    }

    var isRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: rawValue).isEmpty
    }
}

enum PlaybackState {
    case playing, paused, stopped
}

/// Current state as displayed by the widget.
struct NowPlayingInfo: Equatable {
    var source: PlayerApp
    var state: PlaybackState
    var title: String
    var artist: String
    var album: String
    /// Track identifier, used to know when to reload the artwork.
    var trackID: String

    var isActive: Bool { state != .stopped && !title.isEmpty }
}
