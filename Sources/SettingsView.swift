// The Settings window: a black monospace "receipt".

import SwiftUI
import AppKit
import UniformTypeIdentifiers

private let monoWidth = 34 // characters per line
private let ink = Color(white: 0.93)
private let dim = Color(white: 0.5)
private let green = Color(red: 0.30, green: 0.85, blue: 0.39)
private let salmon = Color(hex: 0xF0917A) // pastel salmon

private let fontSize: CGFloat = 18 // was 14; about 30% larger
private let appRowHeight: CGFloat = 24
private let maxAppRows = 5
private func mono(_ size: CGFloat = fontSize) -> Font { .system(size: size, design: .monospaced) }
// Width of one character, so an app icon takes exactly 3 characters of the line.
private let charWidth = ("M" as NSString).size(withAttributes: [.font: NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)]).width

// "LEFT ........ RIGHT", filled with dots to the full line width.
private func dots(_ left: String, _ right: String, width: Int = monoWidth) -> String {
    let fill = max(2, width - left.count - right.count - 2)
    return left + " " + String(repeating: ".", count: fill) + " " + right
}

// A whole line you can click; it lights up under the mouse.
private struct MonoRow<Label: View>: View {
    let action: () -> Void
    @ViewBuilder var label: Label
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            label
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(hovering ? Color.white.opacity(0.12) : .clear)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

struct SettingsView: View {
    @ObservedObject var settings: Settings
    @State private var startAtLogin = LoginItem.isOn

    private var installedExcluded: [String] {
        settings.excludedApps.filter { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) != nil }
    }

    private let styles: [(QuoteStyle, String, String)] = [
        (.curly, "“Hi”", "CURLY"), (.straight, "\"Hi\"", "STRAIGHT"),
        (.german, "„Hi“", "GERMAN"), (.french, "«Hi»", "FRENCH"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header: a thin line, PAIRS large and bold, a thin line.
            HStack(spacing: 10) {
                Rectangle().fill(Color(white: 0.28)).frame(height: 1.5)
                Text("PAIRS")
                    .font(.system(size: 29, weight: .bold, design: .monospaced))
                    .foregroundStyle(ink)
                    .fixedSize()
                Rectangle().fill(Color(white: 0.28)).frame(height: 1.5)
            }
            .frame(width: charWidth * CGFloat(monoWidth))
            // Tagline under the header.
            Text("A tiny macOS app that auto-closes quotes and brackets, everywhere you type, systemwide.")
                .foregroundStyle(dim)
                .multilineTextAlignment(.center)
                .frame(width: charWidth * CGFloat(monoWidth))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            gap
            gap

            MonoRow(action: { settings.enabled.toggle() }) {
                onOff(dots("AUTO-CLOSE", settings.enabled ? "[ON]" : "[OFF]"), settings.enabled)
            }
            gap

            Group {
                heading("CLOSE THESE FOR ME:")
                check("“ ”  DOUBLE QUOTES", \.doubleQuotes)
                check("( )  PARENTHESES", \.parens)
                check("[ ]  SQUARE BRACKETS", \.brackets)
                check("{ }  CURLY BRACES", \.braces)
                check("` `  BACKTICKS", \.backticks)
                gap

                heading("QUOTE STYLE:")
                ForEach(styles, id: \.0) { style, sample, name in
                    let on = settings.quoteStyle == style
                    MonoRow(action: { settings.quoteStyle = style }) {
                        HStack(spacing: 0) {
                            Text(on ? "(•)" : "( )").foregroundStyle(on ? green : ink)
                            Text(" \(sample)  \(name)").foregroundStyle(ink)
                        }
                    }
                }
                gap

                heading("OFF IN THESE APPS:")
                if installedExcluded.isEmpty { Text("NONE").foregroundStyle(dim) }
                // Scrolls after 5 apps, so the window stays short enough for a 13-inch screen.
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(installedExcluded, id: \.self) { id in
                            MonoRow(action: { settings.setExcluded(id, false) }) {
                                HStack(spacing: 0) {
                                    appIcon(id).frame(width: charWidth * 3, alignment: .leading)
                                    Text(dots(appName(id), "[×]", width: monoWidth - 3)).foregroundStyle(ink)
                                }
                                .frame(height: appRowHeight)
                            }
                            .help("Turn Pairs back on in this app")
                        }
                    }
                }
                .frame(width: charWidth * CGFloat(monoWidth),
                       height: CGFloat(min(installedExcluded.count, maxAppRows)) * appRowHeight)
                .scrollIndicators(installedExcluded.count > maxAppRows ? .visible : .hidden)
                HStack(spacing: 0) {
                    MonoRow(action: { pickAppsToExclude(settings) }) {
                        Text("[+ ADD APP]").foregroundStyle(ink)
                    }
                    .fixedSize()
                    Spacer()
                    MonoRow(action: { settings.excludedApps = Settings.defaultExcludedApps }) {
                        Text("RESET LIST").foregroundStyle(dim)
                    }
                    .fixedSize()
                }
            }
            .opacity(settings.enabled ? 1 : 0.4)

            Text(String(repeating: "_", count: monoWidth)).foregroundStyle(dim)
            gap

            MonoRow(action: {
                startAtLogin.toggle()
                LoginItem.set(startAtLogin)
            }) {
                onOff(dots("OPEN AT LOGIN", startAtLogin ? "[ON]" : "[OFF]"), startAtLogin)
            }
            gap

            HStack(spacing: 0) {
                Text("v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "") · ")
                    .foregroundStyle(dim)
                Link("PAIRS.EFTEGARIE.COM", destination: URL(string: "https://pairs.eftegarie.com")!)
                    .foregroundStyle(ink).underline()
            }
            HStack(spacing: 0) {
                Text("MADE BY ").foregroundStyle(dim)
                Link("AMIN EFTEGARIE", destination: URL(string: "https://eftegarie.com")!)
                    .foregroundStyle(ink).underline()
            }
        }
        .font(mono())
        .lineSpacing(0)
        .fixedSize()
        .padding(.horizontal, 56)
        .padding(.top, 18) // plus the ~28 pt the window keeps free for the close button: PAIRS starts 56 pt from the top, like the sides
        .padding(.bottom, 46)
        .background(Color(white: 0.067))
        .environment(\.colorScheme, .dark)
    }

    private var gap: some View { Spacer().frame(height: 18) }

    private func heading(_ s: String) -> some View { Text(s).foregroundStyle(dim) }


    // Line text in ink, with the [ON]/[OFF] at the end in green or grey.
    private func onOff(_ line: String, _ on: Bool) -> some View {
        let tag = on ? "[ON]" : "[OFF]"
        return HStack(spacing: 0) {
            Text(String(line.dropLast(tag.count))).foregroundStyle(ink)
            Text(tag).foregroundStyle(on ? green : salmon)
        }
    }

    private func check(_ label: String, _ key: ReferenceWritableKeyPath<Settings, Bool>) -> some View {
        let on = settings[keyPath: key]
        return MonoRow(action: { settings[keyPath: key].toggle() }) {
            HStack(spacing: 0) {
                Text(on ? "[x]" : "[ ]").foregroundStyle(on ? green : ink)
                Text(" " + label).foregroundStyle(ink)
            }
        }
    }

    private func appIcon(_ id: String) -> some View {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
        return Image(nsImage: url.map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSImage())
            .resizable()
            .frame(width: 23, height: 23)
    }

    private func appName(_ id: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return id }
        let name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
        let upper = name.uppercased()
        let room = monoWidth - 9
        return upper.count > room ? String(upper.prefix(room - 1)) + "…" : upper
    }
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
