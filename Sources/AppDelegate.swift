// Menu bar item, windows, and wiring between settings and the key tap.

import Cocoa
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let settings = Settings.shared
    let engine = PairEngine()
    lazy var tap = KeyTap(engine: engine)
    let permission = Permission()

    private var statusItem: NSStatusItem!
    private var frontApp: NSRunningApplication?
    private var activeHere = false
    private var windows: [String: NSWindow] = [:]

    func applicationDidFinishLaunching(_ note: Notification) {
        engine.options = settings.pairOptions
        _ = Updates.shared // starts the daily update check
        settings.onChange = { [weak self] in self?.settingsChanged() }
        tap.isActive = { [weak self] in self?.activeHere ?? false }

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        // ⌘W closes Pairs windows (menu bar apps have no File menu to provide it).
        let main = NSMenu()
        let window = NSMenuItem()
        window.submenu = NSMenu()
        window.submenu?.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        main.addItem(window)
        NSApp.mainMenu = main

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            self?.frontApp = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            self?.engine.reset()
            self?.updateActive()
            self?.shareSelection()
        }
        frontApp = NSWorkspace.shared.frontmostApplication

        permission.onTrusted = { [weak self] in self?.startTap() }
        if permission.trusted { startTap() } else { permission.watch() }

        let defaults = UserDefaults.standard
        let firstRun = !defaults.bool(forKey: "didFirstRun")
        if firstRun {
            defaults.set(true, forKey: "didFirstRun")
            LoginItem.set(true)
        }
        // First run, or no permission yet: Settings opens with the ACCESSIBILITY [ALLOW] line on top.
        if firstRun || !permission.trusted || CommandLine.arguments.contains("--settings") { showSettings() }
        updateActive()
    }

    // Opening Pairs again (Finder, Spotlight) shows the settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return false
    }

    // Chrome-based browsers and Electron apps (Claude, Slack, Discord...) hide
    // their text from other apps until asked; selection wrapping needs to read it.
    // Electron listens to AXManualAccessibility (once is enough). Chrome-based
    // browsers only listen to AXEnhancedUserInterface and switch it off again
    // after a restart or a quiet while, so browsers are asked on every switch.
    private var sharedPids: Set<pid_t> = []
    private static let browserPrefixes = [
        "com.google.Chrome", "com.brave.Browser", "com.microsoft.edgemac",
        "company.thebrowser.", "com.vivaldi.Vivaldi", "com.operasoftware.Opera",
        "org.chromium.Chromium", "ai.perplexity.comet", "com.openai.atlas",
    ]
    private func shareSelection() {
        guard activeHere, permission.trusted, let front = frontApp else { return }
        let pid = front.processIdentifier
        let id = front.bundleIdentifier ?? ""
        let isBrowser = Self.browserPrefixes.contains { id.hasPrefix($0) }
        guard isBrowser || !sharedPids.contains(pid) else { return }
        sharedPids.insert(pid)
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.2)
        if isBrowser {
            AXUIElementSetAttributeValue(app, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue)
        } else {
            AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue)
        }
    }

    private func startTap() {
        if !tap.start() { NSLog("Pairs: could not start the key tap") }
        updateActive()
        shareSelection()
    }

    private func settingsChanged() {
        engine.options = settings.pairOptions
        engine.reset()
        updateActive()
    }

    private func updateActive() {
        let id = frontApp?.bundleIdentifier ?? ""
        activeHere = settings.enabled && !settings.isExcluded(id) && id != Bundle.main.bundleIdentifier
        updateIcon()
    }

    private func updateIcon() {
        guard let button = statusItem?.button else { return }
        button.image = MenuBarIcon.make()
        let working = tap.isRunning && settings.enabled
        button.appearsDisabled = !working
        button.toolTip = !tap.isRunning ? "Pairs needs the Accessibility permission"
            : settings.enabled ? "Pairs is on" : "Pairs is off"
    }

    // MARK: menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        if Updates.shared.installNow != nil {
            menu.addItem(item("Update Available: Restart Pairs", #selector(installUpdate)))
            menu.addItem(.separator())
        }

        if !tap.isRunning {
            menu.addItem(item("Allow Pairs in Accessibility…", #selector(showSettings)))
            menu.addItem(.separator())
        }

        let on = item("On", #selector(toggleEnabled), key: "")
        on.state = settings.enabled ? .on : .off
        menu.addItem(on)

        if let app = frontApp, let id = app.bundleIdentifier, id != Bundle.main.bundleIdentifier {
            let name = app.localizedName ?? id
            // Says what clicking does, so no checkmark is needed.
            let verb = settings.isExcluded(id) ? "Turn On" : "Turn Off"
            let off = item("\(verb) in \(name)", #selector(toggleThisApp), key: "")
            off.isEnabled = settings.enabled
            off.representedObject = id
            menu.addItem(off)
        }

        menu.addItem(.separator())
        menu.addItem(item("Settings…", #selector(showSettings), key: ","))
        menu.addItem(.separator())
        menu.addItem(item("Quit Pairs", #selector(NSApplication.terminate(_:)), key: "q"))
    }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
        i.target = action == #selector(NSApplication.terminate(_:)) ? NSApp : self
        return i
    }

    @objc private func toggleEnabled() { settings.enabled.toggle() }
    @objc private func installUpdate() { Updates.shared.installNow?() }

    @objc private func toggleThisApp(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        settings.setExcluded(id, !settings.isExcluded(id))
    }

    // MARK: windows

    @objc func showSettings() {
        permission.watch()
        show("settings", title: "Pairs Settings", frameless: true, background: NSColor(white: 0.067, alpha: 1),
             SettingsView(settings: settings, permission: permission))
    }

    private func show<V: View>(_ key: String, title: String, frameless: Bool = false, background: NSColor? = nil, _ view: V) {
        NSApp.activate(ignoringOtherApps: true)
        if let w = windows[key] {
            w.makeKeyAndOrderFront(nil)
            return
        }
        let w = NSWindow(contentViewController: NSHostingController(rootView: view))
        w.title = title
        w.styleMask = [.titled, .closable]
        if frameless {
            // Content runs under a clear title bar; only the close button shows.
            w.styleMask.insert(.fullSizeContentView)
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isOpaque = false
            w.backgroundColor = .clear
            w.isMovableByWindowBackground = true
            w.standardWindowButton(.miniaturizeButton)?.isHidden = true
            w.standardWindowButton(.zoomButton)?.isHidden = true
        }
        if let background {
            w.isOpaque = true
            w.backgroundColor = background
            w.appearance = NSAppearance(named: .darkAqua)
        }
        w.isReleasedWhenClosed = false
        // Size the window to its content first, then put it in the exact middle of the screen.
        // (NSWindow.center() sits it higher on purpose, and a later resize pushed it to the menu bar.)
        if let size = w.contentViewController?.view.fittingSize, size.width > 0 { w.setContentSize(size) }
        if let area = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame {
            w.setFrameOrigin(NSPoint(x: (area.midX - w.frame.width / 2).rounded(),
                                     y: (area.midY - w.frame.height / 2).rounded()))
        }
        w.makeKeyAndOrderFront(nil)
        windows[key] = w
        // Drop the window when closed, so its animations stop.
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: w, queue: .main) { [weak self] _ in
            self?.windows[key] = nil
        }
    }
}
