import AppKit

/// Window background blur with a continuously adjustable radius, using the **private** CoreGraphics
/// functions `CGSSetWindowBackgroundBlurRadius` and `CGSDefaultConnectionForThread`
/// (the same technique terminal emulators use).
///
/// The functions are loaded at runtime (`dlsym`): if they disappear in a future macOS release,
/// `isAvailable` is `false`, the app does not crash and simply makes the background more opaque.
/// Undocumented API: incompatible with the Mac App Store, and it may change at any time.
enum WindowBlur {
    private typealias SetBlurFunction = @convention(c) (UInt32, UInt32, UInt32) -> Int32
    private typealias DefaultConnectionFunction = @convention(c) () -> UInt32

    private static let functions: (setBlur: SetBlurFunction, connection: DefaultConnectionFunction)? = {
        let frameworkPath = "/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices"
        let handle = dlopen(frameworkPath, RTLD_LAZY)
        let global = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT

        func lookup(_ name: String) -> UnsafeMutableRawPointer? {
            if let handle, let symbol = dlsym(handle, name) { return symbol }
            return dlsym(global, name)
        }

        guard let setSymbol = lookup("CGSSetWindowBackgroundBlurRadius"),
              let connectionSymbol = lookup("CGSDefaultConnectionForThread") else { return nil }
        return (
            unsafeBitCast(setSymbol, to: SetBlurFunction.self),
            unsafeBitCast(connectionSymbol, to: DefaultConnectionFunction.self)
        )
    }()

    static var isAvailable: Bool { functions != nil }

    /// Applies the blur. The window must already be on screen (its `windowNumber` is only valid then),
    /// non-opaque, with a clear background. The radius is clamped to 1...64: 0 would permanently
    /// disable the blur for this window.
    @discardableResult
    static func set(radius: Int, on window: NSWindow) -> Bool {
        guard let functions, window.windowNumber > 0 else { return false }
        let clamped = UInt32(min(max(radius, 1), 64))
        let status = functions.setBlur(functions.connection(), UInt32(window.windowNumber), clamped)
        if status != 0 { NSLog("WindowBlur: CGSSetWindowBackgroundBlurRadius returned %d", status) }
        return status == 0
    }
}
