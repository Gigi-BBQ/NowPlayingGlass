import AppKit
import SwiftUI

// MARK: - Simplified choices offered in the settings page

/// Screen corner the widget is anchored to.
enum ScreenCorner: String, Codable, CaseIterable {
    case topLeft, topRight, bottomLeft, bottomRight

    var label: String {
        switch self {
        case .topLeft: return "Top left"
        case .topRight: return "Top right"
        case .bottomLeft: return "Bottom left"
        case .bottomRight: return "Bottom right"
        }
    }
}

/// Appearance, forced or following the system.
enum AppearanceMode: String, Codable, CaseIterable {
    case system, light, dark

    var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

/// Side of the square widget, in points.
enum WidgetSize: String, Codable, CaseIterable {
    case small, medium, large

    var points: CGFloat {
        switch self {
        case .small: return 120
        case .medium: return 160
        case .large: return 200
        }
    }

    var label: String {
        switch self {
        case .small: return "Small"
        case .medium: return "Medium"
        case .large: return "Large"
        }
    }
}

/// Text weight. The title is always one step heavier than the "artist – album" line and the buttons.
enum TextWeight: String, Codable, CaseIterable {
    case light, medium, bold

    var label: String {
        switch self {
        case .light: return "Light"
        case .medium: return "Medium"
        case .bold: return "Bold"
        }
    }

    /// Title weight.
    var title: Font.Weight {
        switch self {
        case .light: return .regular
        case .medium: return .semibold
        case .bold: return .bold
        }
    }

    /// Weight of "artist – album" and of the button icons (one step below the title).
    var secondary: Font.Weight {
        switch self {
        case .light: return .light
        case .medium: return .medium
        case .bold: return .semibold
        }
    }
}

/// Duration of the slide animation from the screen edge.
enum SlideSpeed: String, Codable, CaseIterable {
    case fast, normal, slow

    var seconds: TimeInterval {
        switch self {
        case .fast: return 0.2
        case .normal: return 0.35
        case .slow: return 0.6
        }
    }

    var label: String {
        switch self {
        case .fast: return "Fast"
        case .normal: return "Normal"
        case .slow: return "Slow"
        }
    }
}

// MARK: - User settings (persisted)

/// What the user can adjust in the settings page. Default values are the app's defaults.
struct UserSettings: Codable, Equatable {
    // Window
    var corner: ScreenCorner = .bottomLeft
    var size: WidgetSize = .medium
    var alwaysOnTop = true

    // Background
    /// Blur radius in points, 0...64 (`WindowBlur` applies a minimum of 1).
    var blurRadius: Double = 40
    var tintRed: Double = 0
    var tintGreen: Double = 0
    var tintBlue: Double = 0
    /// 0...100
    var tintPercent: Double = 30
    /// 0...100
    var highlightPercent: Double = 16
    var appearance: AppearanceMode = .system

    // Text and animations
    var textWeight: TextWeight = .medium
    var bounce = true
    var slideSpeed: SlideSpeed = .normal

    // Behavior
    /// Seconds before hiding the widget once no media is active.
    var hideDelay: Double = 3

    enum CodingKeys: String, CodingKey {
        case corner, size, alwaysOnTop
        case blurRadius, tintRed, tintGreen, tintBlue, tintPercent, highlightPercent, appearance
        case textWeight, bounce, slideSpeed
        case hideDelay
    }
}

extension UserSettings {
    /// Lenient decoding: a missing field (added in a newer version) takes its default value,
    /// and unknown fields (removed in a newer version) are ignored.
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        corner = try c.decodeIfPresent(ScreenCorner.self, forKey: .corner) ?? corner
        size = try c.decodeIfPresent(WidgetSize.self, forKey: .size) ?? size
        alwaysOnTop = try c.decodeIfPresent(Bool.self, forKey: .alwaysOnTop) ?? alwaysOnTop
        blurRadius = try c.decodeIfPresent(Double.self, forKey: .blurRadius) ?? blurRadius
        tintRed = try c.decodeIfPresent(Double.self, forKey: .tintRed) ?? tintRed
        tintGreen = try c.decodeIfPresent(Double.self, forKey: .tintGreen) ?? tintGreen
        tintBlue = try c.decodeIfPresent(Double.self, forKey: .tintBlue) ?? tintBlue
        tintPercent = try c.decodeIfPresent(Double.self, forKey: .tintPercent) ?? tintPercent
        highlightPercent = try c.decodeIfPresent(Double.self, forKey: .highlightPercent) ?? highlightPercent
        appearance = try c.decodeIfPresent(AppearanceMode.self, forKey: .appearance) ?? appearance
        textWeight = try c.decodeIfPresent(TextWeight.self, forKey: .textWeight) ?? textWeight
        bounce = try c.decodeIfPresent(Bool.self, forKey: .bounce) ?? bounce
        slideSpeed = try c.decodeIfPresent(SlideSpeed.self, forKey: .slideSpeed) ?? slideSpeed
        hideDelay = try c.decodeIfPresent(Double.self, forKey: .hideDelay) ?? hideDelay
    }

    /// Background tint, for the color picker.
    var tintColor: Color {
        get { Color(.sRGB, red: tintRed, green: tintGreen, blue: tintBlue, opacity: 1) }
        set {
            let ns = NSColor(newValue).usingColorSpace(.sRGB) ?? .black
            tintRed = Double(ns.redComponent)
            tintGreen = Double(ns.greenComponent)
            tintBlue = Double(ns.blueComponent)
        }
    }
}

// MARK: - Observable storage

/// Single source of truth for the settings: saved to UserDefaults on every change, and observed by
/// the widget view (rendering) and by the window controller (position, size, blur).
@MainActor
final class AppSettings: ObservableObject {
    static let shared = AppSettings()
    private static let storageKey = "userSettings.v1"

    @Published var values: UserSettings {
        didSet { save() }
    }

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(UserSettings.self, from: data) {
            values = decoded
        } else {
            values = UserSettings()
        }
    }

    func reset() { values = UserSettings() }

    private func save() {
        guard let data = try? JSONEncoder().encode(values) else { return }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }

    /// Full configuration derived from the current settings.
    var config: GlassConfig { Self.makeConfig(values) }

    static func makeConfig(_ values: UserSettings) -> GlassConfig {
        var config = GlassConfig(settings: values)
        // If the private blur is missing (future macOS change), make the background more opaque
        // so the text stays readable.
        if !WindowBlur.isAvailable {
            config.tintOpacity = max(config.tintOpacity, 0.6)
        }
        return config
    }
}
