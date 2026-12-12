// The welcome window: Liquid Glass on macOS 26+, frosted material before that.

import SwiftUI
import AppKit

// MARK: glass helpers

extension View {
    @ViewBuilder
    func glass<S: Shape>(in shape: S, tint: Color? = nil, interactive: Bool = false, clear: Bool = false) -> some View {
        if #available(macOS 26.0, *) {
            glassEffect(GlassStyle.make(tint: tint, interactive: interactive, clear: clear), in: shape)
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

extension View {
    // Bright top edge, like light catching the glass.
    func glassEdge<S: InsettableShape>(_ shape: S) -> some View {
        overlay {
            shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.85), .white.opacity(0.05)],
                                              startPoint: .top, endPoint: .bottom), lineWidth: 1)
                .allowsHitTesting(false)
        }
    }
}

@available(macOS 26.0, *)
enum GlassStyle {
    static func make(tint: Color?, interactive: Bool, clear: Bool = false) -> Glass {
        var g = clear ? Glass.clear : Glass.regular
        if let tint { g = g.tint(tint) }
        if interactive { g = g.interactive() }
        return g
    }
}

// MARK: background

// Plain frosted window glass: the desktop shows through, softly blurred.
// With liquid: true, Apple's Liquid Glass (macOS 26+), so wallpaper colours shine through.
struct Backdrop: NSViewRepresentable {
    var liquid = false

    func makeNSView(context: Context) -> NSView {
        if liquid, #available(macOS 26.0, *) {
            let g = NSGlassEffectView()
            g.cornerRadius = 26
            return g
        }
        let v = NSVisualEffectView()
        v.material = .underWindowBackground
        v.blendingMode = .behindWindow
        v.state = .active
        return v
    }

    func updateNSView(_ view: NSView, context: Context) {}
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

// A grey keyboard key with a dark bottom edge, so it reads as 3D.
struct Keycap: View {
    let label: String
    let pressed: Bool

    private let size: CGFloat = 66
    private let depth: CGFloat = 7

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 11, style: .continuous)
        ZStack(alignment: .top) {
            // Side wall, darker toward the bottom.
            shape.fill(LinearGradient(colors: [Color(hex: 0x1E1E20), Color(hex: 0x0B0B0C)],
                                      startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: size + depth)
            // Face.
            ZStack {
                shape.fill(LinearGradient(colors: [Color(hex: 0x4A4A4E), Color(hex: 0x38383B)],
                                          startPoint: .top, endPoint: .bottom))
                shape.strokeBorder(LinearGradient(stops: [
                    .init(color: .white.opacity(0.35), location: 0),
                    .init(color: .white.opacity(0.06), location: 0.5),
                    .init(color: .black.opacity(0.25), location: 1),
                ], startPoint: .top, endPoint: .bottom), lineWidth: 1.1)
                Text(label)
                    .font(.system(size: 26, weight: .regular))
                    .foregroundStyle(.white.opacity(0.92))
            }
            .frame(width: size, height: size)
            .offset(y: pressed ? depth - 2 : 0)
        }
        .frame(width: size, height: size + depth, alignment: .top)
        .shadow(color: .black.opacity(pressed ? 0.2 : 0.35), radius: pressed ? 3 : 9, y: pressed ? 2 : 4)
    }
}

struct Demo: View {
    private struct Example { let key: String; let before: String; let after: String }
    private let examples = [
        Example(key: "(", before: "f(", after: ")"),
        Example(key: "\"", before: "“", after: "”"),
        Example(key: "[", before: "[", after: "]"),
        Example(key: "{", before: "{", after: "}"),
    ]
    @State private var keyIndex = 0   // the key shown
    @State private var textIndex: Int? = 0  // the text shown; nil = empty until the key is pressed
    @State private var pressed = false
    private let timer = Timer.publish(every: 1.8, on: .main, in: .common).autoconnect()

    var body: some View {
        let key = examples[keyIndex]
        HStack(spacing: 18) {
            Keycap(label: key.key, pressed: pressed)

            Image(systemName: "arrow.right")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.secondary)

            ZStack {
                HStack(spacing: 1) {
                    if let i = textIndex { Text(examples[i].before).transition(.opacity) }
                    BlinkingCursor()
                    if let i = textIndex { Text(examples[i].after).transition(.opacity) }
                }
                .font(.system(size: 40, weight: .medium, design: .serif))
            }
            .frame(width: 160, height: 66)
            .glass(in: Capsule(), clear: true)
            .glassEdge(Capsule())
        }
        .onReceive(timer) { _ in
            // Next key appears and the field empties; then the key is pressed and the text appears.
            keyIndex = (keyIndex + 1) % examples.count // swap the label at once, no blur
            withAnimation(.easeOut(duration: 0.15)) { textIndex = nil }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(.easeOut(duration: 0.08)) { pressed = true }
                withAnimation(.easeOut(duration: 0.12)) { textIndex = keyIndex }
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
            Backdrop(liquid: true).ignoresSafeArea()
            // A light wash (dark in Dark Mode), so text stays readable over dark windows behind.
            Color(nsColor: .windowBackgroundColor).opacity(0.55).ignoresSafeArea()

            VStack(spacing: 0) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 108, height: 108)
                    .shadow(color: .black.opacity(0.18), radius: 18, y: 10)
                    .padding(.top, 34)

                Text("Pairs")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .padding(.top, 10)

                Text("Auto-close quotes and brackets,\neverywhere you type, systemwide.")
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
                .glass(in: Capsule(), tint: Color.white.opacity(0.45), clear: true)
                .glassEdge(Capsule())
                .shadow(color: .black.opacity(0.12), radius: 8, y: 2)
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
