// The Accessibility permission (asked for in the Settings window).

import SwiftUI
import AppKit

final class Permission: ObservableObject {
    @Published private(set) var trusted = AXIsProcessTrusted()
    var onTrusted: (() -> Void)?
    private var timer: Timer?

    func watch() {
        guard !trusted, timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] t in
            guard let self, AXIsProcessTrusted() else { return }
            t.invalidate()
            self.timer = nil
            withAnimation(.spring(duration: 0.6, bounce: 0.3)) { self.trusted = true }
            self.onTrusted?()
        }
    }

    // Shows the system alert, which also adds Pairs to the Accessibility list.
    func ask() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
        watch()
    }

    // Opens the Accessibility page straight away, without the system alert (its default button is Deny).
    // A failed key-tap attempt first puts Pairs in the list there, so the user only has to switch it on.
    func openSettingsDirectly() {
        if let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                        eventsOfInterest: 1 << CGEventType.keyDown.rawValue,
                                        callback: { _, _, event, _ in Unmanaged.passUnretained(event) }, userInfo: nil) {
            CFMachPortInvalidate(port)
        }
        openSettings()
        watch()
    }

    func openSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
}
