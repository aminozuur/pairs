// The welcome window: Liquid Glass on macOS 26+, frosted material before that.

import SwiftUI
import AppKit

// MARK: glass helpers

extension View {
    @ViewBuilder
    func glass<S: Shape>(in shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(macOS 26.0, *) {
            glassEffect(GlassStyle.make(tint: tint, interactive: interactive), in: shape)
        } else {
            background((tint ?? .clear).opacity(0.3), in: shape)
                .background(.ultraThinMaterial, in: shape)
        }
    }

    @ViewBuilder
    func glassButton(prominent: Bool = false) -> some View {
        if #available(macOS 26.0, *) {
            if prominent { buttonStyle(.glassProminent) } else { buttonStyle(.glass) }
        } else {
            if prominent { buttonStyle(.borderedProminent) } else { buttonStyle(.bordered) }
        }
    }
}

@available(macOS 26.0, *)
enum GlassStyle {
    static func make(tint: Color?, interactive: Bool) -> Glass {
        var g = Glass.regular
        if let tint { g = g.tint(tint) }
        if interactive { g = g.interactive() }
        return g
    }
}

// MARK: background

// Plain frosted window glass: the desktop shows through, softly blurred.
struct Backdrop: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .underWindowBackground
        v.blendingMode = .behindWindow
        v.state = .active
        return v
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

// MARK: live demo

struct BlinkingCursor: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { context in
            let on = Int(context.date.timeIntervalSinceReferenceDate * 2) % 2 == 0
            Capsule()
                .fill(Color.accentColor)
                .frame(width: 3, height: 38)
                .opacity(on ? 1 : 0.15)
                .animation(.easeInOut(duration: 0.15), value: on)
        }
    }
}

// A Mac keyboard key: shifted character on top, plain one below.
struct Keycap: View {
    let top: String
    let bottom: String
    let shifted: Bool   // which of the two characters this press types
    let pressed: Bool
    @Environment(\.colorScheme) private var scheme

    private let size: CGFloat = 66
    private let depth: CGFloat = 4

    var body: some View {
        let dark = scheme == .dark
        let face = dark ? Color(hex: 0x3A3A3D) : Color.white
        let side = dark ? Color(hex: 0x1C1C1E) : Color(hex: 0xC4C4CA)
        let shape = RoundedRectangle(cornerRadius: 11, style: .continuous)
        ZStack(alignment: .top) {
            shape.fill(side)
                .frame(width: size, height: size)
                .offset(y: depth)
            ZStack {
                shape.fill(face)
                shape.strokeBorder(Color.black.opacity(dark ? 0.4 : 0.08), lineWidth: 0.5)
                VStack(spacing: 3) {
                    Text(top).opacity(shifted ? 1 : 0.35)
                    Text(bottom).opacity(shifted ? 0.35 : 1)
                }
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(dark ? Color.white : Color(hex: 0x1C1C1E))
            }
            .frame(width: size, height: size)
            .offset(y: pressed ? depth - 1 : 0)
        }
        .frame(width: size, height: size + depth, alignment: .top)
        .shadow(color: .black.opacity(pressed ? 0.06 : 0.14), radius: pressed ? 1 : 4, y: pressed ? 1 : 3)
    }
}

struct Demo: View {
    private struct Example {
        let top: String, bottom: String, shifted: Bool
        let before: String, after: String
    }
    private let examples = [
        Example(top: "(", bottom: "9", shifted: true, before: "f(", after: ")"),
        Example(top: "\"", bottom: "'", shifted: true, before: "“", after: "”"),
        Example(top: "{", bottom: "[", shifted: false, before: "[", after: "]"),
        Example(top: "\"", bottom: "'", shifted: false, before: "don’", after: ""),
        Example(top: "{", bottom: "[", shifted: true, before: "{", after: "}"),
    ]
    @State private var keyIndex = 0   // the key shown
    @State private var textIndex = 0  // the text shown (changes when the key is pressed)
    @State private var pressed = false
    private let timer = Timer.publish(every: 1.8, on: .main, in: .common).autoconnect()

    var body: some View {
        let key = examples[keyIndex], ex = examples[textIndex]
        HStack(spacing: 18) {
            Keycap(top: key.top, bottom: key.bottom, shifted: key.shifted, pressed: pressed)

            Image(systemName: "arrow.right")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.secondary)

            ZStack {
                HStack(spacing: 1) {
                    Text(ex.before)
                    BlinkingCursor()
                    Text(ex.after)
                }
                .font(.system(size: 40, weight: .medium, design: .serif))
                .id(textIndex)
                .transition(.blurReplace)
            }
            .frame(width: 160, height: 66)
            .glass(in: Capsule())
        }
        .onReceive(timer) { _ in
            // Show the next key, press it, then the text appears.
            withAnimation(.smooth(duration: 0.25)) { keyIndex = (keyIndex + 1) % examples.count }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                withAnimation(.easeOut(duration: 0.08)) { pressed = true }
                withAnimation(.smooth(duration: 0.4)) { textIndex = keyIndex }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                    withAnimation(.spring(duration: 0.25, bounce: 0.4)) { pressed = false }
                }
            }
        }
    }
}

// MARK: welcome

struct WelcomeView: View {
    @ObservedObject var permission: Permission
    @State private var startAtLogin = LoginItem.isOn
    var done: () -> Void

    var body: some View {
        ZStack {
            Backdrop().ignoresSafeArea()

            VStack(spacing: 0) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 108, height: 108)
                    .shadow(color: .black.opacity(0.18), radius: 18, y: 10)
                    .padding(.top, 34)

                Text("Pairs")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .padding(.top, 10)

                Text("Closes your brackets and quotes,\nin every app.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)

                Demo().padding(.top, 34)

                permissionArea
                    .frame(height: 100)
                    .padding(.top, 24)

                Spacer(minLength: 0)

                HStack {
                    Toggle("Open at login", isOn: Binding(
                        get: { startAtLogin },
                        set: { startAtLogin = $0; LoginItem.set($0) }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)

                    Spacer()

                    Button(action: done) {
                        Text(permission.trusted ? "Done" : "Later").padding(.horizontal, 10)
                    }
                    .glassButton()
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
                }
                .padding(.horizontal, 26)
                .padding(.bottom, 22)
            }
        }
        .frame(width: 460, height: 556)
    }

    @ViewBuilder
    private var permissionArea: some View {
        if permission.trusted {
            Label {
                Text("You’re all set. Pairs is on.")
            } icon: {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            }
                .font(.headline)
                .padding(.horizontal, 24)
                .frame(height: 50)
                .glass(in: Capsule(), tint: .green.opacity(0.25))
                .transition(.scale(scale: 0.85).combined(with: .opacity))
        } else {
            VStack(spacing: 12) {
                Button { permission.ask() } label: {
                    Label("Allow Keyboard Access", systemImage: "keyboard")
                        .font(.headline)
                        .padding(.horizontal, 12)
                }
                .glassButton(prominent: true)
                .controlSize(.extraLarge)

                Text("Pairs only reacts to the key you just pressed.\nNothing you type is saved or sent.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button("Open System Settings") { permission.openSettings() }
                    .buttonStyle(.link)
                    .font(.caption)
            }
            .transition(.opacity)
        }
    }
}
