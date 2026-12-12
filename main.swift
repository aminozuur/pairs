// Pairs: types the closing bracket or curly quote for you, in every app.
// ( [ { -> () [] {} with the cursor in between.
// "     -> “” (or a single ” right after a word), ' -> ’ after a word, else ‘.
// Typing the closing mark yourself steps over the one Pairs added.
// Backspace right after an opening mark removes both.
// Code editors and terminals are left alone (they pair by themselves).

import Cocoa
import ApplicationServices
import ServiceManagement

let pairsMarker: Int64 = 0x5041_4952 // tags events Pairs posts itself

// Apps where Pairs does nothing.
let excludedApps: Set<String> = [
    "com.microsoft.VSCode", "com.microsoft.VSCodeInsiders", "com.vscodium",
    "com.todesktop.230313mzl4w4u92", // Cursor
    "com.exafunction.windsurf", "dev.zed.Zed", "com.apple.dt.Xcode",
    "com.sublimetext.4", "com.sublimetext.3", "com.panic.Nova",
    "com.apple.Terminal", "com.googlecode.iterm2", "com.mitchellh.ghostty",
    "dev.warp.Warp-Stable", "net.kovidgoyal.kitty", "org.alacritty",
    "com.github.wez.wezterm",
]

struct Pending {
    var closer: String
    var count: Int // characters typed between the opener and the cursor
}

final class Pairer {
    var enabled = UserDefaults.standard.object(forKey: "enabled") as? Bool ?? true {
        didSet { UserDefaults.standard.set(enabled, forKey: "enabled"); reset() }
    }
    var stack: [Pending] = []
    var lastChar: Character?
    var frontIsExcluded = false
    var tap: CFMachPort?

    func reset() { stack.removeAll(); lastChar = nil }

    func updateFrontApp() {
        let id = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
        frontIsExcluded = excludedApps.contains(id) || id.hasPrefix("com.jetbrains.")
        reset()
    }

    // MARK: posting

    func key(_ code: CGKeyCode, _ text: String? = nil) -> [CGEvent] {
        var out: [CGEvent] = []
        for down in [true, false] {
            guard let e = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down) else { continue }
            e.flags = []
            if let text {
                let units = Array(text.utf16)
                e.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
            }
            e.setIntegerValueField(.eventSourceUserData, value: pairsMarker)
            out.append(e)
        }
        return out
    }

    func post(_ events: [CGEvent], _ proxy: CGEventTapProxy) {
        for e in events { e.tapPostEvent(proxy) }
    }

    // MARK: actions

    func insertPair(_ open: String, _ close: String, _ proxy: CGEventTapProxy) {
        post(key(0, open + close) + key(123), proxy) // 123 = left arrow
        if !stack.isEmpty { stack[stack.count - 1].count += 1 }
        stack.append(Pending(closer: close, count: 0))
        lastChar = open.last
    }

    func insertText(_ text: String, _ proxy: CGEventTapProxy) {
        post(key(0, text), proxy)
        typed(text.last!)
    }

    func stepOver(_ proxy: CGEventTapProxy) {
        post(key(124), proxy) // 124 = right arrow
        let child = stack.removeLast()
        if !stack.isEmpty { stack[stack.count - 1].count += child.count + 1 }
        lastChar = child.closer.last
    }

    func typed(_ c: Character) {
        if !stack.isEmpty { stack[stack.count - 1].count += 1 }
        lastChar = c
    }

    // Right after a word, a number or closing punctuation: a quote here closes.
    func afterWord() -> Bool {
        guard let c = lastChar else { return false }
        if c.isLetter || c.isNumber { return true }
        return ".,!?;:)]}”’%".contains(c)
    }

    // MARK: the event tap

    func handle(_ proxy: CGEventTapProxy, _ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)

        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            reset()
            return pass
        }
        if type == .leftMouseDown || type == .rightMouseDown || type == .otherMouseDown {
            reset()
            return pass
        }
        guard type == .keyDown, enabled, !frontIsExcluded else { return pass }
        if event.getIntegerValueField(.eventSourceUserData) == pairsMarker { return pass }

        let flags = event.flags
        if flags.contains(.maskCommand) || flags.contains(.maskControl) || flags.contains(.maskAlternate) {
            reset()
            return pass
        }
        let code = event.getIntegerValueField(.keyboardEventKeycode)

        if code == 51 { // backspace
            lastChar = nil
            guard !stack.isEmpty else { return pass }
            if stack[stack.count - 1].count > 0 {
                stack[stack.count - 1].count -= 1
                return pass
            }
            // Cursor sits right after an opener Pairs added: delete both marks.
            stack.removeLast()
            if !stack.isEmpty, stack[stack.count - 1].count > 0 { stack[stack.count - 1].count -= 1 }
            post(key(51) + key(117), proxy) // backspace, then forward delete
            return nil
        }

        // Arrows, Home/End, Page keys, Return, Enter, Tab, Escape, forward delete.
        let resetKeys: Set<Int64> = [123, 124, 125, 126, 115, 119, 116, 121, 36, 76, 48, 53, 117]
        if resetKeys.contains(code) { reset(); return pass }

        if event.getIntegerValueField(.keyboardEventAutorepeat) != 0 { reset(); return pass }

        var length = 0
        var chars = [UniChar](repeating: 0, count: 4)
        event.keyboardGetUnicodeString(maxStringLength: 4, actualStringLength: &length, unicodeString: &chars)
        let s = String(utf16CodeUnits: chars, count: length)
        guard s.count == 1, let c = s.first else { reset(); return pass }

        let top = stack.last?.closer
        switch c {
        case "(": insertPair("(", ")", proxy); return nil
        case "[": insertPair("[", "]", proxy); return nil
        case "{": insertPair("{", "}", proxy); return nil
        case ")", "]", "}":
            if top == String(c) { stepOver(proxy); return nil }
            typed(c); return pass
        case "\"":
            if top == "”" { stepOver(proxy); return nil }
            if afterWord() { insertText("”", proxy) } else { insertPair("“", "”", proxy) }
            return nil
        case "'":
            insertText(afterWord() ? "’" : "‘", proxy)
            return nil
        default:
            typed(c); return pass
        }
    }
}

let pairer = Pairer()

func tapCallback(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    pairer.handle(proxy, type, event)
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var toggleItem: NSMenuItem!
    var loginItem: NSMenuItem!
    var permissionItem: NSMenuItem!
    var waitTimer: Timer?

    func applicationDidFinishLaunching(_ note: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        permissionItem = NSMenuItem(title: "Needs Accessibility permission…", action: #selector(openSettings), keyEquivalent: "")
        toggleItem = NSMenuItem(title: "On", action: #selector(toggle), keyEquivalent: "")
        loginItem = NSMenuItem(title: "Start at login", action: #selector(toggleLogin), keyEquivalent: "")
        menu.addItem(permissionItem)
        menu.addItem(toggleItem)
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Pairs", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { _ in pairer.updateFrontApp() }
        pairer.updateFrontApp()

        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        if AXIsProcessTrustedWithOptions(opts) {
            startTap()
        } else {
            waitTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                if AXIsProcessTrusted() { self?.waitTimer?.invalidate(); self?.startTap() }
            }
        }
        refresh()
    }

    func startTap() {
        let mask: CGEventMask = (1 << CGEventType.keyDown.rawValue)
            | (1 << CGEventType.leftMouseDown.rawValue)
            | (1 << CGEventType.rightMouseDown.rawValue)
            | (1 << CGEventType.otherMouseDown.rawValue)
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                          options: .defaultTap, eventsOfInterest: mask,
                                          callback: tapCallback, userInfo: nil) else { refresh(); return }
        pairer.tap = tap
        let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        refresh()
    }

    func refresh() {
        let running = pairer.tap != nil
        permissionItem.isHidden = running
        toggleItem.state = pairer.enabled ? .on : .off
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        statusItem.button?.title = running && pairer.enabled ? "“”" : "“ ”"
        statusItem.button?.alphaValue = running && pairer.enabled ? 1 : 0.4
    }

    @objc func toggle() { pairer.enabled.toggle(); refresh() }

    @objc func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch { NSSound.beep() }
        refresh()
    }

    @objc func openSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
