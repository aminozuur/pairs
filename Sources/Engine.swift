// The typing rules of Pairs, with no macOS event code, so they can be tested.

import Foundation

enum QuoteStyle: String, CaseIterable, Identifiable {
    case curly, straight, german, french

    var id: String { rawValue }

    var label: String {
        switch self {
        case .curly: return "English   “double”  ‘single’"
        case .straight: return "Straight   \"double\"  'single'"
        case .german: return "German   „double“  ‚single‘"
        case .french: return "French   «double»  ‹single›"
        }
    }

    var double: (open: String, close: String) {
        switch self {
        case .curly: return ("“", "”")
        case .straight: return ("\"", "\"")
        case .german: return ("„", "“")
        case .french: return ("«", "»")
        }
    }

    var single: (open: String, close: String) {
        switch self {
        case .curly: return ("‘", "’")
        case .straight: return ("'", "'")
        case .german: return ("‚", "‘")
        case .french: return ("‹", "›")
        }
    }

    var apostrophe: String { self == .straight ? "'" : "’" }
}

struct PairOptions: Equatable {
    var parens = true
    var brackets = true
    var braces = true
    var doubleQuotes = true
    var singleQuotes = true
    var style: QuoteStyle = .curly
}

enum KeyInput: Equatable {
    case character(Character)
    case backspace
    case cursorMoved // arrows, clicks, Return, app switch...: forget what Pairs added
}

enum Output: Equatable {
    case text(String), left, right, backspace, forwardDelete
}

enum Decision: Equatable {
    case pass               // let the key through unchanged
    case replace([Output])  // swallow the key and type these instead
}

final class PairEngine {
    struct Pending {
        var closer: String
        var count: Int // characters between the opener and the cursor
    }

    var options = PairOptions()
    private(set) var stack: [Pending] = []
    private(set) var lastChar: Character?
    private var singleOpen = false // an opening single quote is waiting for its closer

    func reset() {
        stack.removeAll()
        lastChar = nil
        singleOpen = false
    }

    func handle(_ input: KeyInput) -> Decision {
        switch input {
        case .cursorMoved: reset(); return .pass
        case .backspace: return backspace()
        case .character(let c): return character(c)
        }
    }

    private func backspace() -> Decision {
        lastChar = nil
        guard let top = stack.last else { return .pass }
        if top.count > 0 {
            stack[stack.count - 1].count -= 1
            return .pass
        }
        // The cursor sits right after an opener Pairs added: delete both marks.
        stack.removeLast()
        bumpParent(-1)
        return .replace([.backspace, .forwardDelete])
    }

    private func character(_ c: Character) -> Decision {
        let top = stack.last?.closer
        let style = options.style
        switch c {
        case "(" where options.parens: return pair("(", ")")
        case "[" where options.brackets: return pair("[", "]")
        case "{" where options.braces: return pair("{", "}")
        case ")", "]", "}":
            if top == String(c) { return stepOver() }
        case "\"" where options.doubleQuotes:
            let q = style.double
            if top == q.close { return stepOver() }
            if afterWord() { return style == .straight ? typed(c) : insert(q.close) }
            return pair(q.open, q.close)
        case "'" where options.singleQuotes && style != .straight:
            // Single quotes are not paired: the same key also types apostrophes.
            if !afterWord() {
                singleOpen = true
                return insert(style.single.open)
            }
            if singleOpen {
                singleOpen = false
                return insert(style.single.close)
            }
            return insert(style.apostrophe)
        default:
            break
        }
        return typed(c)
    }

    // Right after a word, a number or closing punctuation, a quote closes.
    private func afterWord() -> Bool {
        guard let c = lastChar else { return false }
        if c.isLetter || c.isNumber { return true }
        let s = options.style
        return (".,!?;:)]}%" + s.double.close + s.single.close + s.apostrophe).contains(c)
    }

    private func bumpParent(_ n: Int) {
        guard !stack.isEmpty else { return }
        stack[stack.count - 1].count = max(0, stack[stack.count - 1].count + n)
    }

    private func pair(_ open: String, _ close: String) -> Decision {
        bumpParent(1)
        stack.append(Pending(closer: close, count: 0))
        if stack.count > 64 { stack.removeFirst() }
        lastChar = open.last
        return .replace([.text(open + close), .left])
    }

    private func insert(_ s: String) -> Decision {
        bumpParent(1)
        lastChar = s.last
        return .replace([.text(s)])
    }

    private func typed(_ c: Character) -> Decision {
        bumpParent(1)
        lastChar = c
        return .pass
    }

    private func stepOver() -> Decision {
        let child = stack.removeLast()
        bumpParent(child.count + 1)
        lastChar = child.closer.last
        return .replace([.right])
    }
}
