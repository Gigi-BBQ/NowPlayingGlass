import AppKit
import Combine
import SwiftUI

enum MoveDirection {
    case north, south, east, west
}

/// Action triggered by a keyboard shortcut (active while the widget is the key window).
enum WidgetKeyAction {
    case player(PlayerCommand)
    case move(MoveDirection)
    case toggleVisibility
    case openSettings

    /// - Space: play / pause
    /// - ⌘ ← / ⌘ →: previous / next
    /// - ⌘ ⇧ + arrow: move to the neighboring corner (N, S, E, W)
    /// - ⌘ H: hide the widget
    /// - ⌘ ,: open the settings
    init?(event: NSEvent) {
        let flags = event.modifierFlags
        let cmd = flags.contains(.command)
        let shift = flags.contains(.shift)
        guard !flags.contains(.option), !flags.contains(.control) else { return nil }

        switch event.keyCode {
        case 49 where !cmd && !shift: self = .player(.playPause)
        case 123 where cmd && !shift: self = .player(.previous)
        case 124 where cmd && !shift: self = .player(.next)
        case 126 where cmd && shift: self = .move(.north)
        case 125 where cmd && shift: self = .move(.south)
        case 123 where cmd && shift: self = .move(.west)
        case 124 where cmd && shift: self = .move(.east)
        case 4 where cmd && !shift: self = .toggleVisibility
        case 43 where cmd && !shift: self = .openSettings
        default: return nil
        }
    }
}

/// Hosting view that lets the first click through even when the window is not yet the key window.
private final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Borderless panel that does not activate the application on click: buttons respond on the first
/// click without stealing focus from the frontmost app, and the window can still become key
/// (to receive shortcuts) as soon as it is clicked.
private final class WidgetWindow: NSPanel {
    var onKeyAction: ((WidgetKeyAction) -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// Prevents the system from pushing the window under the menu bar or the Dock.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }

    // Safety net: the controller's local monitor normally handles these events first.
    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, let action = WidgetKeyAction(event: event) {
            if !event.isARepeat { onKeyAction?(action) }
            return
        }
        super.sendEvent(event)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if let action = WidgetKeyAction(event: event) {
            if !event.isARepeat { onKeyAction?(action) }
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}

/// Manages the window anchored to a corner of the main screen: slide-in from the edge on appearance,
/// delayed hiding once no media is active, keyboard shortcuts, corner-to-corner moves, manual hiding,
/// and live application of the settings (corner, size, blur, window level, appearance).
@MainActor
final class WidgetWindowController {
    private let window: WidgetWindow
    private let model: NowPlayingModel
    private let settings: AppSettings
    private var config: GlassConfig
    private var cancellables = Set<AnyCancellable>()
    private var hideWork: DispatchWorkItem?
    private var keyMonitor: Any?
    private var globalHotKey: GlobalHotKey?
    private var isShown = false
    /// There is an active media (playing or paused).
    private var mediaActive = false
    /// Hidden at the user's request: the widget stays hidden even if media is active.
    private var userHidden = false

    init(model: NowPlayingModel, settings: AppSettings) {
        self.model = model
        self.settings = settings
        let config = settings.config
        self.config = config

        let side = config.size
        window = WidgetWindow(
            contentRect: NSRect(x: 0, y: 0, width: side, height: side),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.hidesOnDeactivate = false  // an NSPanel hides by default when the app is no longer active
        window.becomesKeyOnlyIfNeeded = false

        let host = FirstMouseHostingView(rootView: NowPlayingView(model: model, settings: settings))
        host.sizingOptions = []
        host.frame = NSRect(x: 0, y: 0, width: side, height: side)
        // Round the window itself: the system applies the blur to its whole rectangle,
        // which would otherwise stick out of the widget's rounded corners.
        host.wantsLayer = true
        host.layer?.cornerCurve = .continuous
        host.layer?.masksToBounds = true
        window.contentView = host

        applyWindowProperties()

        window.onKeyAction = { [weak self] action in
            MainActor.assumeIsolated { self?.handle(action) }
        }

        // Local monitor: sees keyboard events before the rest of the app (including the "Hide" menu's ⌘H).
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let handled = MainActor.assumeIsolated { self?.handleKeyEvent(event) ?? false }
            return handled ? nil : event
        }

        // Global shortcut: hide / show the widget from any app.
        if let spec = config.globalToggleHotKey {
            globalHotKey = GlobalHotKey(spec: spec) { [weak self] in
                MainActor.assumeIsolated { self?.toggleVisibility() }
            }
        }

        model.$info
            .map { $0?.isActive ?? false }
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] active in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.mediaActive = active
                    if active { self.show() } else { self.scheduleHide() }
                }
            }
            .store(in: &cancellables)

        // Settings: subscribe to the emitted value (`$values` publishes before the write, `receive(on:)`
        // makes it available) and apply changes live.
        settings.$values
            .removeDuplicates()
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] values in
                MainActor.assumeIsolated { self?.settingsChanged(values) }
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, self.isShown else { return }
                    self.window.setFrame(self.targetFrame(), display: true)
                }
            }
            .store(in: &cancellables)
    }

    // MARK: Settings

    /// Window properties that depend on the settings.
    private func applyWindowProperties() {
        window.appearance = config.nsAppearance
        window.isFloatingPanel = config.alwaysOnTop
        window.level = config.alwaysOnTop ? .floating : .normal
        window.contentView?.layer?.cornerRadius = config.size * config.cornerRadiusRatio
    }

    private func settingsChanged(_ values: UserSettings) {
        let old = config
        config = AppSettings.makeConfig(values)
        applyWindowProperties()

        guard isShown else { return }   // otherwise show() will use the new configuration
        if old.size != config.size || old.corner != config.corner {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = config.slideDuration
                ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                window.animator().setFrame(targetFrame(), display: true)
            }
        }
        WindowBlur.set(radius: config.blurRadius, on: window)
    }

    // MARK: Shortcuts

    private func handleKeyEvent(_ event: NSEvent) -> Bool {
        guard NSApp.keyWindow === window, let action = WidgetKeyAction(event: event) else { return false }
        if !event.isARepeat { handle(action) }
        return true
    }

    private func handle(_ action: WidgetKeyAction) {
        switch action {
        case .player(let command): model.send(command)
        case .move(let direction): move(direction)
        case .toggleVisibility: toggleVisibility()
        case .openSettings: SettingsWindowController.shared.show()
        }
    }

    /// Hides the widget (until the user shows it again) or shows it again if media is active.
    func toggleVisibility() {
        if userHidden {
            userHidden = false
            if mediaActive { show() }
        } else {
            userHidden = true
            hideWork?.cancel()
            hideWork = nil
            hide()
        }
    }

    /// Moves to the neighboring corner in the requested direction (no wrap-around). The corner is part of
    /// the settings: it is saved, and the settings change is what triggers the animation.
    private func move(_ direction: MoveDirection) {
        let current = config.corner
        var top = (current == .topLeft || current == .topRight)
        var left = (current == .topLeft || current == .bottomLeft)
        switch direction {
        case .north: top = true
        case .south: top = false
        case .west: left = true
        case .east: left = false
        }
        let newCorner: ScreenCorner
        switch (top, left) {
        case (true, true): newCorner = .topLeft
        case (true, false): newCorner = .topRight
        case (false, true): newCorner = .bottomLeft
        case (false, false): newCorner = .bottomRight
        }
        guard newCorner != current else { return }
        settings.values.corner = newCorner
    }

    // MARK: Geometry

    /// Main screen (the one with the menu bar).
    private var screen: NSScreen { NSScreen.screens.first ?? NSScreen.main! }

    /// Final position: the widget sits `margin` away from the edge of the usable area (excluding menu bar and Dock).
    private func targetFrame() -> NSRect {
        let vf = screen.visibleFrame
        let side = config.size
        let m = config.margin
        let x: CGFloat
        let y: CGFloat
        switch config.corner {
        case .topLeft:     x = vf.minX + m;        y = vf.maxY - m - side
        case .topRight:    x = vf.maxX - m - side; y = vf.maxY - m - side
        case .bottomLeft:  x = vf.minX + m;        y = vf.minY + m
        case .bottomRight: x = vf.maxX - m - side; y = vf.minY + m
        }
        return NSRect(x: x, y: y, width: side, height: side)
    }

    /// Start / end position of the animation: off screen, beyond the nearest edge.
    private func hiddenFrame() -> NSRect {
        var frame = targetFrame()
        switch config.corner {
        case .topLeft, .bottomLeft:   frame.origin.x = screen.frame.minX - frame.width
        case .topRight, .bottomRight: frame.origin.x = screen.frame.maxX
        }
        return frame
    }

    // MARK: Display

    private func show() {
        hideWork?.cancel()
        hideWork = nil
        guard !isShown, !userHidden else { return }
        isShown = true

        window.setFrame(hiddenFrame(), display: false)
        window.orderFrontRegardless()
        // After ordering front: the window number is only valid from then on.
        WindowBlur.set(radius: config.blurRadius, on: window)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = config.slideDuration
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            window.animator().setFrame(targetFrame(), display: true)
        }
    }

    private func scheduleHide() {
        guard isShown, hideWork == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.hide() }
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + config.hideDelay, execute: work)
    }

    private func hide() {
        hideWork = nil
        guard isShown else { return }
        isShown = false

        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = config.slideDuration
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            window.animator().setFrame(hiddenFrame(), display: true)
        }, completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, !self.isShown else { return }
                self.window.orderOut(nil)
            }
        })
    }
}
