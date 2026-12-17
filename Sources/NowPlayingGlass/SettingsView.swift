import AppKit
import SwiftUI

/// Settings page: changes apply to the widget live and are saved.
struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @State private var launchAtLogin = LaunchAtLogin.isEnabled

    /// Version shown in the credits (read from Info.plist, "1.0" when running without a bundle).
    private var version: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0"
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("Window") {
                    Picker("Screen corner", selection: $settings.values.corner) {
                        ForEach(ScreenCorner.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    Picker("Size", selection: $settings.values.size) {
                        ForEach(WidgetSize.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Toggle("Keep above other windows", isOn: $settings.values.alwaysOnTop)
                }

                Section("Background") {
                    ValueSlider(title: "Blur", value: $settings.values.blurRadius, range: 0...64)
                    ColorPicker("Tint", selection: tintBinding, supportsOpacity: false)
                    ValueSlider(title: "Tint opacity", value: $settings.values.tintPercent)
                    ValueSlider(title: "Highlight", value: $settings.values.highlightPercent)
                    Picker("Appearance", selection: $settings.values.appearance) {
                        ForEach(AppearanceMode.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Text & Animations") {
                    Picker("Text weight", selection: $settings.values.textWeight) {
                        ForEach(TextWeight.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Toggle("Button bounce", isOn: $settings.values.bounce)
                    Picker("Slide speed", selection: $settings.values.slideSpeed) {
                        ForEach(SlideSpeed.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Behavior") {
                    Stepper(
                        "Hide after \(Int(settings.values.hideDelay)) s with no media",
                        value: $settings.values.hideDelay, in: 0...30, step: 1
                    )
                    Toggle("Launch at login", isOn: $launchAtLogin)
                        .disabled(!LaunchAtLogin.isAvailable)
                        .onChange(of: launchAtLogin) { _, newValue in
                            guard LaunchAtLogin.isEnabled != newValue else { return }
                            LaunchAtLogin.isEnabled = newValue
                            launchAtLogin = LaunchAtLogin.isEnabled   // reflect the actual system state
                        }
                }

                Section {
                    Button("Reset Settings", role: .destructive) { settings.reset() }
                }
            }
            .formStyle(.grouped)

            // Credits
            VStack(spacing: 2) {
                Text("NowPlayingGlass v\(version)")
                Text("Made by Gigi ★")
                Text("Released under the GNU GPL v2")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.vertical, 12)
        }
        .frame(width: 480, height: 640)
    }

    private var tintBinding: Binding<Color> {
        Binding(
            get: { settings.values.tintColor },
            set: { settings.values.tintColor = $0 }
        )
    }
}

/// Slider with the value displayed on the right. Continuous (no `step`), so no tick marks are drawn.
private struct ValueSlider: View {
    let title: String
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...100

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 8) {
                Slider(value: $value, in: range)
                    .frame(width: 200)
                Text("\(Int(value.rounded()))")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 30, alignment: .trailing)
            }
        }
    }
}

/// Opens the settings window (created once, then reused).
@MainActor
final class SettingsWindowController {
    static let shared = SettingsWindowController()
    private var window: NSWindow?

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: SettingsView(settings: .shared))
            let window = NSWindow(contentViewController: hosting)
            window.title = "NowPlayingGlass Settings"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        // The app has no Dock icon: activate it explicitly so the window comes to the front.
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}
