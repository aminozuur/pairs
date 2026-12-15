// Saved settings (UserDefaults) and the login item.

import Foundation
import ServiceManagement

final class Settings: ObservableObject {
    static let shared = Settings()

    // Code editors and terminals pair brackets themselves, so Pairs stays off there.
    static let defaultExcludedApps: [String] = [
        "com.microsoft.VSCode", "com.microsoft.VSCodeInsiders", "com.vscodium",
        "com.todesktop.230313mzl4w4u92", // Cursor
        "com.exafunction.windsurf", "dev.zed.Zed", "com.apple.dt.Xcode",
        "com.sublimetext.4", "com.sublimetext.3", "com.panic.Nova",
        "com.jetbrains.intellij", "com.jetbrains.intellij.ce", "com.jetbrains.pycharm",
        "com.jetbrains.pycharm.ce", "com.jetbrains.WebStorm", "com.jetbrains.goland",
        "com.jetbrains.PhpStorm", "com.jetbrains.rider", "com.jetbrains.CLion",
        "com.jetbrains.rubymine", "com.jetbrains.fleet", "com.google.android.studio",
        "com.apple.Terminal", "com.googlecode.iterm2", "com.mitchellh.ghostty",
        "dev.warp.Warp-Stable", "net.kovidgoyal.kitty", "org.alacritty",
        "com.github.wez.wezterm",
    ]

    private let d = UserDefaults.standard
    var onChange: (() -> Void)?

    @Published var enabled: Bool { didSet { save(enabled, "enabled") } }
    @Published var parens: Bool { didSet { save(parens, "parens") } }
    @Published var brackets: Bool { didSet { save(brackets, "brackets") } }
    @Published var braces: Bool { didSet { save(braces, "braces") } }
    @Published var doubleQuotes: Bool { didSet { save(doubleQuotes, "doubleQuotes") } }
    @Published var backticks: Bool { didSet { save(backticks, "backticks") } }
    @Published var wrap: Bool { didSet { save(wrap, "wrap") } }
    @Published var quoteStyle: QuoteStyle { didSet { save(quoteStyle.rawValue, "quoteStyle") } }
    @Published var excludedApps: [String] { didSet { save(excludedApps, "excludedApps") } }

    private init() {
        d.register(defaults: [
            "enabled": true, "parens": true, "brackets": true, "braces": true,
            "doubleQuotes": true, "backticks": true, "wrap": true,
            "quoteStyle": QuoteStyle.curly.rawValue,
            "excludedApps": Settings.defaultExcludedApps,
        ])
        enabled = d.bool(forKey: "enabled")
        parens = d.bool(forKey: "parens")
        brackets = d.bool(forKey: "brackets")
        braces = d.bool(forKey: "braces")
        doubleQuotes = d.bool(forKey: "doubleQuotes")
        backticks = d.bool(forKey: "backticks")
        wrap = d.bool(forKey: "wrap")
        quoteStyle = QuoteStyle(rawValue: d.string(forKey: "quoteStyle") ?? "") ?? .curly
        excludedApps = d.stringArray(forKey: "excludedApps") ?? Settings.defaultExcludedApps
    }

    private func save(_ value: Any, _ key: String) {
        d.set(value, forKey: key)
        onChange?()
    }

    var pairOptions: PairOptions {
        PairOptions(parens: parens, brackets: brackets, braces: braces,
                    doubleQuotes: doubleQuotes, backticks: backticks, wrap: wrap, style: quoteStyle)
    }

    func isExcluded(_ bundleID: String) -> Bool { excludedApps.contains(bundleID) }

    func setExcluded(_ bundleID: String, _ excluded: Bool) {
        if excluded, !excludedApps.contains(bundleID) { excludedApps.append(bundleID) }
        if !excluded { excludedApps.removeAll { $0 == bundleID } }
    }
}

enum LoginItem {
    static var isOn: Bool { SMAppService.mainApp.status == .enabled }

    static func set(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("Pairs: could not change the login item: \(error)")
        }
    }
}
