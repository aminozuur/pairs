// Watches key presses (needs the Accessibility permission) and lets the
// engine decide. Pairs never stores or sends what you type.

import Cocoa

final class KeyTap {
    static let marker: Int64 = 0x5041_4952 // tags the keys Pairs types itself

    let engine: PairEngine
    var isActive: () -> Bool = { true }
    private(set) var port: CFMachPort?

    init(engine: PairEngine) { self.engine = engine }

    var isRunning: Bool { port != nil }

    @discardableResult
    func start() -> Bool {
        guard port == nil else { return true }
        let types: [CGEventType] = [.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        let me = Unmanaged.passUnretained(self).toOpaque()
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: mask,
            callback: { proxy, type, event, refcon in
                let tap = Unmanaged<KeyTap>.fromOpaque(refcon!).takeUnretainedValue()
                return tap.handle(proxy, type, event)
            },
            userInfo: me
        ) else { return false }
        self.port = port
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, port, 0), .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        return true
    }

    // Arrows, Home/End, Page Up/Down, Return, Enter, Tab, Escape, forward delete.
    private static let cursorKeys: Set<Int64> = [123, 124, 125, 126, 115, 119, 116, 121, 36, 76, 48, 53, 117]

    private func handle(_ proxy: CGEventTapProxy, _ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)

        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let port { CGEvent.tapEnable(tap: port, enable: true) }
            engine.reset()
            return pass
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            engine.reset()
            return pass
        case .keyDown:
            break
        default:
            return pass
        }

        if event.getIntegerValueField(.eventSourceUserData) == KeyTap.marker { return pass }
        guard isActive() else { engine.reset(); return pass }

        // Shortcuts. Option stays allowed: some keyboards need it for brackets.
        let flags = event.flags
        if flags.contains(.maskCommand) || flags.contains(.maskControl) {
            engine.reset()
            return pass
        }

        let code = event.getIntegerValueField(.keyboardEventKeycode)
        let input: KeyInput
        if code == 51 {
            input = .backspace
        } else if KeyTap.cursorKeys.contains(code) || event.getIntegerValueField(.keyboardEventAutorepeat) != 0 {
            input = .cursorMoved
        } else {
            var length = 0
            var chars = [UniChar](repeating: 0, count: 4)
            event.keyboardGetUnicodeString(maxStringLength: 4, actualStringLength: &length, unicodeString: &chars)
            let s = String(utf16CodeUnits: chars, count: length)
            // Dead keys and other keys with no single character: start fresh.
            input = (s.count == 1 ? s.first.map(KeyInput.character) : nil) ?? .cursorMoved
        }

        switch engine.handle(input) {
        case .pass:
            return pass
        case .replace(let outputs):
            for out in outputs { post(out, proxy) }
            return nil
        }
    }

    private func post(_ out: Output, _ proxy: CGEventTapProxy) {
        let (code, text): (CGKeyCode, String?) = {
            switch out {
            case .text(let s): return (0, s)
            case .left: return (123, nil)
            case .right: return (124, nil)
            case .backspace: return (51, nil)
            case .forwardDelete: return (117, nil)
            }
        }()
        for down in [true, false] {
            guard let e = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down) else { continue }
            e.flags = []
            if let text {
                let units = Array(text.utf16)
                e.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
            }
            e.setIntegerValueField(.eventSourceUserData, value: KeyTap.marker)
            e.tapPostEvent(proxy)
        }
    }
}
