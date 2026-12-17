import Foundation

/// Runs AppleScripts on a dedicated serial queue (NSAppleScript is not thread-safe).
final class ScriptRunner: @unchecked Sendable {
    static let shared = ScriptRunner()
    private let queue = DispatchQueue(label: "nowplayingglass.applescript")

    /// Runs a script and delivers the result on the main queue.
    func run(_ source: String, completion: (@Sendable (NSAppleEventDescriptor?) -> Void)? = nil) {
        queue.async {
            var error: NSDictionary?
            let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
            if let error {
                NSLog("AppleScript error: %@", error)
            }
            if let completion {
                DispatchQueue.main.async { completion(error == nil ? result : nil) }
            }
        }
    }
}
