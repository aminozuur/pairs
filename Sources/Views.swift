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
            self.trusted = true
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

// A small key-cap, then what appears.
struct DemoRow: View {
    let key: String
    let before: String
    let after: String

    var body: some View {
        HStack(spacing: 12) {
            Text(key)
                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                .frame(width: 30, height: 30)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color(nsColor: .controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.secondary.opacity(0.4)))
            Image(systemName: "arrow.right").foregroundStyle(.secondary)
            HStack(spacing: 0) {
                Text(before)
                Rectangle().fill(Color.accentColor).frame(width: 2, height: 18)
                Text(after)
            }
            .font(.system(size: 17, design: .serif))
        }
    }
}

struct WelcomeView: View {
    @ObservedObject var permission: Permission
    @State private var startAtLogin = LoginItem.isOn
    var done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 16) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 72, height: 72)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Welcome to Pairs").font(.title.bold())
                    Text("Pairs types the closing bracket or quote for you, in every app.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(alignment: .top, spacing: 36) {
                VStack(alignment: .leading, spacing: 10) {
                    DemoRow(key: "(", before: "(", after: ")")
                    DemoRow(key: "[", before: "[", after: "]")
                }
                VStack(alignment: .leading, spacing: 10) {
                    DemoRow(key: "\"", before: "“", after: "”")
                    DemoRow(key: "'", before: "don’", after: "t")
                }
            }
            .padding(.leading, 4)

            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    Text("One step: allow Pairs to see your typing").font(.headline)
                    Text("macOS asks this for every app that reacts to keys. Pairs only looks at the key you just pressed. It never saves or sends what you type.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if permission.trusted {
                        Label("Allowed. Pairs is working.", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.body.weight(.medium))
                    } else {
                        HStack {
                            Button("Allow in System Settings…") { permission.ask() }
                                .controlSize(.large)
                            Button("Open the list myself") { permission.openSettings() }
                                .buttonStyle(.link)
                        }
                        Text("Turn on Pairs in Privacy & Security → Accessibility. This window notices it by itself.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(6)
            }

            Toggle("Start Pairs when I log in", isOn: Binding(
                get: { startAtLogin },
                set: { startAtLogin = $0; LoginItem.set($0) }
            ))

            HStack {
                Text("Pairs lives in the menu bar. Click its icon for settings.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(permission.trusted ? "Done" : "Later", action: done)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(28)
        .frame(width: 500)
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
