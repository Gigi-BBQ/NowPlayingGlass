import AppKit
import ServiceManagement
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = NowPlayingModel()
    private var windowController: WidgetWindowController?

    func toggleWidget() { windowController?.toggleVisibility() }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Equivalent of LSUIElement when launched through `swift run` (no bundle).
        NSApp.setActivationPolicy(.accessory)

        windowController = WidgetWindowController(model: model, settings: .shared)
        model.start()

        // Enables launch at login on the very first run; after that it is a setting.
        LaunchAtLogin.registerOnFirstRunIfNeeded(enabled: true)
    }
}

/// Launch at login through SMAppService (requires an .app bundle).
enum LaunchAtLogin {
    static var isAvailable: Bool { Bundle.main.bundleURL.pathExtension == "app" }

    static var isEnabled: Bool {
        get { isAvailable && SMAppService.mainApp.status == .enabled }
        set {
            guard isAvailable else { return }
            do {
                if newValue { try SMAppService.mainApp.register() }
                else { try SMAppService.mainApp.unregister() }
            } catch {
                NSLog("LaunchAtLogin: %@", error.localizedDescription)
            }
        }
    }

    /// Enables launch at login once, then leaves the choice to the user in the settings.
    static func registerOnFirstRunIfNeeded(enabled: Bool) {
        let key = "didApplyLaunchAtLoginDefault"
        guard enabled, isAvailable, !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        isEnabled = true
    }
}

@main
struct NowPlayingGlassApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra("NowPlayingGlass", systemImage: "music.note") {
            Button("Show / Hide Widget") { delegate.toggleWidget() }

            Button("Settings…") { SettingsWindowController.shared.show() }
                .keyboardShortcut(",")

            Divider()

            Button("Quit NowPlayingGlass") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
    }
}
