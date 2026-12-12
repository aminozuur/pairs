// The Welcome and Settings windows.

import SwiftUI
import AppKit
import UniformTypeIdentifiers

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

struct AppRow: View {
    let bundleID: String
    let remove: () -> Void

    var body: some View {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
        HStack {
            if let url {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().frame(width: 20, height: 20)
                Text(FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: ""))
            } else {
                Image(systemName: "app.dashed").frame(width: 20, height: 20)
                Text(bundleID).foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: remove) { Image(systemName: "minus.circle") }
                .buttonStyle(.borderless)
                .help("Turn Pairs back on in this app")
        }
    }
}

struct SettingsView: View {
    @ObservedObject var settings: Settings
    @State private var startAtLogin = LoginItem.isOn

    private var installedExcluded: [String] {
        settings.excludedApps.filter { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) != nil }
    }

    var body: some View {
        Form {
            Section {
                Toggle("On", isOn: $settings.enabled)
                Toggle("Start Pairs when I log in", isOn: Binding(
                    get: { startAtLogin },
                    set: { startAtLogin = $0; LoginItem.set($0) }
                ))
            }

            Section("Close these for me") {
                Toggle("( )   Round brackets", isOn: $settings.parens)
                Toggle("[ ]   Square brackets", isOn: $settings.brackets)
                Toggle("{ }   Curly braces", isOn: $settings.braces)
                Toggle("“ ”   Double quotes", isOn: $settings.doubleQuotes)
                Toggle("’      Apostrophes and single quotes", isOn: $settings.singleQuotes)
                    .help("Single quotes are not closed for you, because the same key types apostrophes.")
            }

            Section("Quote style") {
                Picker("Quote style", selection: $settings.quoteStyle) {
                    ForEach(QuoteStyle.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.radioGroup)
                .labelsHidden()
            }

            Section {
                if installedExcluded.isEmpty {
                    Text("None of your apps.").foregroundStyle(.secondary)
                }
                ForEach(installedExcluded, id: \.self) { id in
                    AppRow(bundleID: id) { settings.setExcluded(id, false) }
                }
                HStack {
                    Button("Add App…", action: addApp)
                    Spacer()
                    Button("Reset List") { settings.excludedApps = Settings.defaultExcludedApps }
                }
            } header: {
                Text("Pairs is off in these apps")
            } footer: {
                Text("Code editors and terminals close brackets themselves, so Pairs stays out of their way. Other editors on this list are hidden until you install them.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 640)
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = true
        panel.prompt = "Turn Off Pairs"
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            if let id = Bundle(url: url)?.bundleIdentifier { settings.setExcluded(id, true) }
        }
    }
}
