import ApplicationServices
import Foundation

enum HotkeyEmitter {
    static func isAccessibilityGranted(prompt: Bool) -> Bool {
        let options = [
            "AXTrustedCheckOptionPrompt": prompt
        ] as CFDictionary

        return AXIsProcessTrustedWithOptions(options)
    }

    static func toggleDictation() {
        let source = CGEventSource(stateID: .hidSystemState)
        let keys: [(CGKeyCode, Bool)] = [
            (55, true),
            (59, true),
            (58, true),
            (2, true),
            (2, false),
            (58, false),
            (59, false),
            (55, false)
        ]

        for (keyCode, isDown) in keys {
            guard let event = CGEvent(
                keyboardEventSource: source,
                virtualKey: keyCode,
                keyDown: isDown
            ) else {
                continue
            }

            event.post(tap: .cghidEventTap)
            Thread.sleep(forTimeInterval: 0.012)
        }
    }
}
