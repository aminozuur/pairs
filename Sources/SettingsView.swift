// The Settings window: a black monospace "receipt".

import SwiftUI
import AppKit
import UniformTypeIdentifiers

private let monoWidth = 34 // characters per line
private let ink = Color(white: 0.93)
private let dim = Color(white: 0.5)
private let green = Color(red: 0.30, green: 0.85, blue: 0.39)
private let off = Color(white: 0.4) // a line that is switched off
private let salmon = Color(hex: 0xF0917A) // pastel salmon

private let fontSize: CGFloat = 14.5
private let appRowHeight: CGFloat = 19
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
    let label: (Bool) -> Label // gets "is the mouse over this line"
    @State private var hovering = false

    init(action: @escaping () -> Void, @ViewBuilder label: @escaping () -> Label) {
        self.action = action
        self.label = { _ in label() }
    }

    init(action: @escaping () -> Void, @ViewBuilder hoverLabel: @escaping (Bool) -> Label) {
        self.action = action
        self.label = hoverLabel
    }

    var body: some View {
        Button(action: { ClickSound.play(); action() }) {
            label(hovering)
                .brightness(hovering ? 0.35 : 0) // dimmed lines stay readable on the blue
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(hovering ? Color(red: 0, green: 0, blue: 0xAA / 255.0) : .clear) // MS-DOS blue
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
            // Header: PAIRS, large and bold, centered.
            Text("PAIRS")
                .font(.system(size: 23, weight: .bold, design: .monospaced))
                .foregroundStyle(ink)
                .frame(width: charWidth * CGFloat(monoWidth))
            // Tagline under the header.
            Text("A TINY MACOS APP THAT AUTO-CLOSES QUOTES AND BRACKETS, EVERYWHERE YOU TYPE, SYSTEMWIDE.")
                .font(mono(fontSize * 0.75))
                .foregroundStyle(dim)
                .multilineTextAlignment(.center)
                .frame(width: charWidth * CGFloat(monoWidth))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)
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
                            // Chosen: green dot, bright line. Others: hollow dot, dimmed.
                            Text(on ? "●" : "○").foregroundStyle(on ? green : off)
                            Text(" \(sample)  \(name)").foregroundStyle(on ? ink : off)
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
                            MonoRow(action: { settings.setExcluded(id, false) }) { hovering in
                                // Under the mouse, [×] becomes a salmon [REMOVE].
                                let tag = hovering ? "[REMOVE]" : "[×]"
                                let line = dots(appName(id), tag, width: monoWidth - 3)
                                HStack(spacing: 0) {
                                    appIcon(id).frame(width: charWidth * 3, alignment: .leading)
                                    Text(String(line.dropLast(tag.count))).foregroundStyle(ink)
                                    Text(tag).foregroundStyle(hovering ? salmon : ink)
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
        .padding(.horizontal, 45)
        // Negative: the window already keeps ~28 pt free for the close button; this pulls PAIRS up to 30 pt from the top.
        .padding(.top, -7)
        .padding(.bottom, 37)
        .background(Color(white: 0.067))
        .environment(\.colorScheme, .dark)
        // Drag anywhere that isn't a clickable line to move the window.
        .gesture(WindowDragGesture())
    }

    private var gap: some View { Spacer().frame(height: 14) }

    private func heading(_ s: String) -> some View { Text(s).foregroundStyle(dim) }


    // Line text in ink, with the [ON]/[OFF] at the end in green or grey.
    // Every switch: bright line with a green [ON], or a dimmed line with a salmon [OFF].
    private func onOff(_ line: String, _ on: Bool) -> some View {
        let tag = on ? "[ON]" : "[OFF]"
        return HStack(spacing: 0) {
            Text(String(line.dropLast(tag.count))).foregroundStyle(on ? ink : off)
            Text(tag).foregroundStyle(on ? green : salmon)
        }
    }

    private func check(_ label: String, _ key: ReferenceWritableKeyPath<Settings, Bool>) -> some View {
        let on = settings[keyPath: key]
        return MonoRow(action: { settings[keyPath: key].toggle() }) {
            onOff(dots(label, on ? "[ON]" : "[OFF]"), on)
        }
    }

    private func appIcon(_ id: String) -> some View {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
        return Image(nsImage: url.map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSImage())
            .resizable()
            .frame(width: 18, height: 18)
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
