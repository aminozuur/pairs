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

// MARK: settings

// A group of settings: a small title, then the controls floating on the window glass.
struct Card<Content: View>: View {
    let title: String
    var footer: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            content
            if let footer {
                Text(footer)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// A glass tile that lights up when chosen.
struct Tile: View {
    let glyph: String
    let label: String
    let isOn: Bool
    var radio = false // pick-one tiles show a radio dot instead of a corner check
    let action: () -> Void
    @State private var hovering = false

    // Faded when off; brighter on hover as a preview.
    private var fade: Double { isOn ? 1 : (hovering ? 0.75 : 0.5) }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Text(glyph)
                    .font(.system(size: 24, weight: .medium, design: .serif))
                    .opacity(fade)
                HStack(spacing: 5) {
                    if radio {
                        // Not faded with the rest, so the empty circles stay easy to see.
                        if isOn {
                            Image(systemName: "smallcircle.filled.circle.fill")
                                .font(.system(size: 14, weight: .bold))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, Color.green)
                        } else {
                            Image(systemName: "circle")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Color.primary.opacity(0.45))
                        }
                    }
                    Text(label)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .opacity(fade)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 68)
            // Hover: the glass gets a little lighter (behind the text, so the text stays crisp).
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(hovering ? 0.2 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glass(in: RoundedRectangle(cornerRadius: 18, style: .continuous),
               tint: isOn ? Color.white.opacity(0.45) : Color.black.opacity(0.08), // grey when not chosen, so chosen tiles stand out on any background
               interactive: true, clear: true)
        .glassEdge(RoundedRectangle(cornerRadius: 18, style: .continuous))
        // Chosen tiles are brighter glass with a slightly deeper shadow; the only colour is the check or dot.
        .shadow(color: .black.opacity(isOn ? 0.12 : 0.05), radius: isOn ? 8 : 5, y: 2)
        // Hover: and its edge a little sharper.
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(hovering ? 0.7 : 0), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .onHover { h in
            // On instantly, off with a short fade.
            withAnimation(h ? nil : .easeOut(duration: 0.15)) { hovering = h }
        }
        .overlay(alignment: .topTrailing) {
            if isOn && !radio {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Color.green)
                    .offset(x: 6, y: -6) // sits on the corner, clear of the glyph
                    .transition(.scale.combined(with: .opacity))
            }
        }
    }
}

struct AppRow: View {
    let bundleID: String
    let remove: () -> Void

    var body: some View {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
        HStack(spacing: 10) {
            if let url {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().frame(width: 24, height: 24)
                Text(FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: ""))
            } else {
                Image(systemName: "app.dashed").frame(width: 24, height: 24)
                Text(bundleID).foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: remove) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            .glass(in: Circle(), interactive: true)
            .help("Turn Pairs back on in this app")
        }
        .padding(.leading, 10)
        .padding(.trailing, 6)
        .padding(.vertical, 6)
        .glass(in: Capsule(), clear: true)
    }
}

struct SettingsView: View {
    @ObservedObject var settings: Settings
    @State private var startAtLogin = LoginItem.isOn

    private var installedExcluded: [String] {
        settings.excludedApps.filter { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) != nil }
    }

    private let styleNames: [QuoteStyle: (name: String, sample: String)] = [
        .curly: ("Curly", "“Hi”"), .straight: ("Straight", "\"Hi\""),
        .german: ("German", "„Hi“"), .french: ("French", "«Hi»"),
    ]

    var body: some View {
        ZStack {
            Backdrop(liquid: true).ignoresSafeArea()
            // A light wash (dark in Dark Mode), so text stays readable over dark windows behind.
            Color(nsColor: .windowBackgroundColor).opacity(0.55).ignoresSafeArea()

            VStack(spacing: 24) {
                header

                // Faded and grey while Pairs is paused; still clickable.
                VStack(spacing: 24) {
                Card(title: "Automatically close these for me") {
                    HStack(spacing: 10) {
                        Tile(glyph: "“ ”", label: "Quotes", isOn: settings.doubleQuotes) { flip(\.doubleQuotes) }
                        Tile(glyph: "( )", label: "Round", isOn: settings.parens) { flip(\.parens) }
                        Tile(glyph: "[ ]", label: "Square", isOn: settings.brackets) { flip(\.brackets) }
                        Tile(glyph: "{ }", label: "Braces", isOn: settings.braces) { flip(\.braces) }
                    }
                }

                Card(title: "Quote style") {
                    HStack(spacing: 10) {
                        ForEach(QuoteStyle.allCases) { style in
                            Tile(glyph: styleNames[style]!.sample, label: styleNames[style]!.name,
                                 isOn: settings.quoteStyle == style, radio: true) {
                                withAnimation(.snappy) { settings.quoteStyle = style }
                            }
                        }
                    }
                }

                Card(title: "Off in these apps",
                     footer: "Code editors close brackets themselves, and in terminals keys are often commands.") {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
                            if installedExcluded.isEmpty {
                                Text("None of your apps.").foregroundStyle(.secondary)
                            }
                            ForEach(installedExcluded, id: \.self) { id in
                                AppRow(bundleID: id) { withAnimation(.snappy) { settings.setExcluded(id, false) } }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: min(CGFloat(max(installedExcluded.count, 1)) * 46, 230))
                    .scrollIndicators(.automatic)

                    HStack {
                        Button(action: addApp) {
                            Label("Add App", systemImage: "plus")
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        // Same white glass as the chosen tiles.
                        .glass(in: Capsule(), tint: Color.white.opacity(0.45), interactive: true, clear: true)
                        .glassEdge(Capsule())
                        .shadow(color: .black.opacity(0.12), radius: 8, y: 2)
                        Spacer()
                        Button("Reset list") {
                            withAnimation(.snappy) { settings.excludedApps = Settings.defaultExcludedApps }
                        }
                        .buttonStyle(.link)
                        .font(.callout)
                    }
                }
                }
                .saturation(settings.enabled ? 1 : 0)
                .opacity(settings.enabled ? 1 : 0.5)
                .animation(.snappy, value: settings.enabled)

                HStack {
                    Toggle("Open at login", isOn: Binding(
                        get: { startAtLogin },
                        set: { startAtLogin = $0; LoginItem.set($0) }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    Spacer()
                    HStack(spacing: 4) {
                        Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "") ·")
                            .foregroundStyle(.secondary)
                        Link("pairs.eftegarie.com", destination: URL(string: "https://pairs.eftegarie.com")!)
                    }
                    .font(.callout)
                }
                .padding(.horizontal, 6)

                HStack(spacing: 4) {
                    Text("Made by").foregroundStyle(.secondary)
                    Link("Amin Eftegarie", destination: URL(string: "https://eftegarie.com")!)
                }
                    .font(.callout)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 6)
                    .padding(.top, -6)
            }
            .padding(.horizontal, 22)
            .padding(.top, 4) // the window already keeps about 28 pt free for the close button
            .padding(.bottom, 18)
        }
        .frame(width: 500)
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 56, height: 56)
                .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
            Text("Pairs").font(.system(size: 26, weight: .bold, design: .rounded))
            Spacer()
            // The status is the switch's label: grey when on, salmon when paused.
            Text(settings.enabled ? "Closing brackets and quotes" : "Paused everywhere")
                .font(.callout.bold())
                .foregroundStyle(settings.enabled ? Color.secondary : Color(hex: 0xF0917A))
                .contentTransition(.opacity)
            Toggle("Pairs", isOn: Binding(
                get: { settings.enabled },
                set: { v in withAnimation(.snappy) { settings.enabled = v } }
            ))
            .toggleStyle(.switch)
            .labelsHidden()
            .help("Turn Pairs on or off in every app")
        }
        .padding(.horizontal, 6)
        .padding(.bottom, 4)
    }

    private func flip(_ key: ReferenceWritableKeyPath<Settings, Bool>) {
        withAnimation(.snappy) { settings[keyPath: key].toggle() }
    }

    private func addApp() { pickAppsToExclude(settings) }
}

// "Add App": choose apps where Pairs stays off.
func pickAppsToExclude(_ settings: Settings) {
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
