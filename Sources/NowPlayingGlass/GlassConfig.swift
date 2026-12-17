import AppKit
import SwiftUI

/// Full configuration used by rendering and by the window.
///
/// Fields in the "Adjustable" section come from the settings page (see `UserSettings`).
/// Fields in the "Fixed" section can only be changed here, in code.
struct GlassConfig {
    // MARK: Adjustable (settings page)
    var corner: ScreenCorner = .bottomLeft
    /// Side of the square widget, in points.
    var size: CGFloat = 160
    var alwaysOnTop: Bool = true
    /// Blur radius in points (`WindowBlur` clamps it to 1...64).
    var blurRadius: Int = 40
    var tint: Color = .black
    var tintOpacity: Double = 0.3
    var highlightOpacity: Double = 0.16
    var appearance: AppearanceMode = .system
    var titleWeight: Font.Weight = .semibold
    var artistWeight: Font.Weight = .medium
    var buttonWeight: Font.Weight = .medium
    /// Scale factor of the button bounce (1 = no bounce).
    var buttonBounceScale: CGFloat = 1.2
    var slideDuration: TimeInterval = 0.35
    /// Delay before hiding the window once no media is active.
    var hideDelay: TimeInterval = 3

    // MARK: Fixed (in code)
    /// Global shortcut to hide / show the widget from any app (nil to disable).
    /// Read once at launch. ⌘H alone cannot be used globally: it would also hide the frontmost app.
    var globalToggleHotKey: HotKeySpec? = .controlOptionCommandH
    /// Margin between the widget and the edges of the screen's usable area (in points).
    var margin: CGFloat = 16
    /// Corner radius, as a proportion of the side (0.5 = circle).
    var cornerRadiusRatio: CGFloat = 0.22
    /// Glowing border.
    var borderWidth: CGFloat = 0.8
    var borderOpacity: Double = 0.35
    /// Inner padding, as a proportion of the side.
    var paddingRatio: CGFloat = 0.09
    /// Artwork side, as a proportion of the widget side.
    var artworkRatio: CGFloat = 0.30
    var artworkCornerRatio: CGFloat = 0.18
    /// Font sizes, as a proportion of the widget side.
    var titleFontRatio: CGFloat = 0.088
    var artistFontRatio: CGFloat = 0.072
    /// Button size, as a proportion of the widget side.
    var buttonRatio: CGFloat = 0.115
    var secondaryOpacity: Double = 0.6
    /// Artwork darkening on hover (the "expand" symbol appears on top).
    var artworkHoverDim: Double = 0.30
    /// Continuous scrolling of "artist – album" when it overflows: speed (pt/s) and gap between two passes.
    var marqueeSpeed: CGFloat = 28
    var marqueeGap: CGFloat = 32
    /// How long the icon stays enlarged before springing back.
    var buttonBounceDuration: TimeInterval = 0.12
}

extension GlassConfig {
    /// Builds the configuration from the user's settings.
    init(settings s: UserSettings) {
        self.init()
        corner = s.corner
        size = s.size.points
        alwaysOnTop = s.alwaysOnTop
        blurRadius = Int(s.blurRadius.rounded())
        tint = s.tintColor
        tintOpacity = s.tintPercent / 100
        highlightOpacity = s.highlightPercent / 100
        appearance = s.appearance
        titleWeight = s.textWeight.title
        artistWeight = s.textWeight.secondary
        buttonWeight = s.textWeight.secondary
        buttonBounceScale = s.bounce ? 1.2 : 1.0
        slideDuration = s.slideSpeed.seconds
        hideDelay = s.hideDelay
    }

    var preferredColorScheme: ColorScheme? {
        switch appearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var nsAppearance: NSAppearance? {
        switch appearance {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}
