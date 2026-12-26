import Carbon.HIToolbox

/// Registers system-wide shortcuts. Uses Carbon because it needs no extra permission
/// and, unlike an event monitor, costs nothing while no shortcut is pressed.
final class HotKeyCenter {
    private let onPress: (ShortcutAction) -> Void
    private var references: [ShortcutAction: EventHotKeyRef] = [:]
    private var eventHandler: EventHandlerRef?

    private static let signature: OSType = 0x434C4950 // "CLIP"

    init(onPress: @escaping (ShortcutAction) -> Void) {
        self.onPress = onPress
        installEventHandler()
    }

    isolated deinit {
        unregisterAll()
        if let eventHandler { RemoveEventHandler(eventHandler) }
    }

    /// Returns `false` if the combination is already taken by another app.
    func register(_ shortcut: Shortcut, for action: ShortcutAction) -> Bool {
        unregister(action)
        guard let id = ShortcutAction.allCases.firstIndex(of: action) else { return false }
        var reference: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(shortcut.keyCode),
            shortcut.carbonModifiers,
            EventHotKeyID(signature: Self.signature, id: UInt32(id)),
            GetApplicationEventTarget(),
            0,
            &reference
        )
        guard status == noErr, let reference else { return false }
        references[action] = reference
        return true
    }

    func unregister(_ action: ShortcutAction) {
        guard let reference = references.removeValue(forKey: action) else { return }
        UnregisterEventHotKey(reference)
    }

    func unregisterAll() {
        references.keys.forEach(unregister)
    }

    private func perform(_ id: UInt32) {
        guard ShortcutAction.allCases.indices.contains(Int(id)) else { return }
        onPress(ShortcutAction.allCases[Int(id)])
    }

    private func installEventHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, context in
                guard let event, let context else { return OSStatus(eventNotHandledErr) }
                var hotKey = EventHotKeyID()
                let status = GetEventParameter(
                    event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                    nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKey
                )
                guard status == noErr else { return status }

                let center = Unmanaged<HotKeyCenter>.fromOpaque(context).takeUnretainedValue()
                let id = hotKey.id
                // Carbon delivers application events on the main thread.
                MainActor.assumeIsolated { center.perform(id) }
                return noErr
            },
            1, &eventType, Unmanaged.passUnretained(self).toOpaque(), &eventHandler
        )
    }
}
