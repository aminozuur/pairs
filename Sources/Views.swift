// The Accessibility permission (used by the Welcome window and the app).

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

    func openSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
}
