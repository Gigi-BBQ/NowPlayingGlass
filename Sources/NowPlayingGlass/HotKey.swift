import Carbon.HIToolbox

/// Key combination for a global shortcut (Carbon modifiers: cmdKey, optionKey, controlKey, shiftKey).
struct HotKeySpec {
    var keyCode: UInt32
    var modifiers: UInt32

    /// ⌃ ⌥ ⌘ H
    static let controlOptionCommandH = HotKeySpec(
        keyCode: UInt32(kVK_ANSI_H),
        modifiers: UInt32(controlKey | optionKey | cmdKey)
    )
}

/// Global shortcut (works while another app is frontmost), no special permission required.
final class GlobalHotKey {
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?

    /// The C callback cannot capture context: the action is stored here (only one global shortcut).
    nonisolated(unsafe) private static var action: (() -> Void)?

    init?(spec: HotKeySpec, action: @escaping () -> Void) {
        GlobalHotKey.action = action

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)
        )
        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, _ in
                GlobalHotKey.action?()
                return noErr
            },
            1, &eventType, nil, &handlerRef
        )
        guard installStatus == noErr else { return nil }

        let id = EventHotKeyID(signature: OSType(0x4E50_4754), id: 1) // 'NPGT'
        let registerStatus = RegisterEventHotKey(
            spec.keyCode, spec.modifiers, id, GetApplicationEventTarget(), 0, &hotKeyRef
        )
        guard registerStatus == noErr else {
            NSLog("GlobalHotKey: registration failed (%d), the key combination may already be in use", registerStatus)
            return nil
        }
    }

    deinit {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        if let handlerRef { RemoveEventHandler(handlerRef) }
        GlobalHotKey.action = nil
    }
}
