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

struct Demo: View {
    private struct Example { let key: String; let before: String; let after: String }
    private let examples = [
        Example(key: "(", before: "f(", after: ")"),
        Example(key: "\"", before: "“", after: "”"),
        Example(key: "[", before: "[", after: "]"),
        Example(key: "'", before: "don’", after: ""),
        Example(key: "{", before: "{", after: "}"),
    ]
    @State private var index = 0
    private let timer = Timer.publish(every: 1.8, on: .main, in: .common).autoconnect()

    var body: some View {
        let ex = examples[index]
        HStack(spacing: 18) {
            ZStack {
                Text(ex.key)
                    .font(.system(size: 32, weight: .semibold, design: .monospaced))
                    .id(index)
                    .transition(.blurReplace)
            }
            .frame(width: 66, height: 66)
            .glass(in: RoundedRectangle(cornerRadius: 20, style: .continuous), interactive: true)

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
                .id(index)
                .transition(.blurReplace)
            }
            .frame(width: 160, height: 66)
            .glass(in: Capsule())
        }
        .onReceive(timer) { _ in
            withAnimation(.smooth(duration: 0.5)) { index = (index + 1) % examples.count }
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
