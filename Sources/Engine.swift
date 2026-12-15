// The typing rules of Pairs, with no macOS event code, so they can be tested.

import Foundation

enum QuoteStyle: String, CaseIterable, Identifiable {
    case curly, straight, german, french

    var id: String { rawValue }

    var double: (open: String, close: String) {
        switch self {
        case .curly: return ("“", "”")
        case .straight: return ("\"", "\"")
        case .german: return ("„", "“")
        case .french: return ("«", "»")
        }
    }
}

struct PairOptions: Equatable {
    var parens = true
    var brackets = true
    var braces = true
    var doubleQuotes = true
    var backticks = true
    var wrap = true // select text, type an opener: pair goes around it
    var style: QuoteStyle = .curly
}

enum KeyInput: Equatable {
    case character(Character)
    case backspace
    case cursorMoved // arrows, clicks, Return, app switch...: forget what Pairs added
}

enum Output: Equatable {
    case text(String), left, right, backspace, forwardDelete
    case selectRight // Shift+Right: grow the selection by one character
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
    // Length of the text Pairs just wrapped, until any other key or click.
    private(set) var wrappedLength: Int?

    func reset() {
        stack.removeAll()
        lastChar = nil
        wrappedLength = nil
    }

    // Cmd+Z right after a wrap: remove both marks and select the text again.
    // The cursor sits after the closer: delete it, step back over the text,
    // delete the opener, then select the text with Shift+Right.
    func undoWrap() -> Decision? {
        guard let n = wrappedLength else { return nil }
        reset()
        return .replace([.backspace] + Array(repeating: Output.left, count: n) + [.backspace]
                        + Array(repeating: Output.selectRight, count: n))
    }

    func handle(_ input: KeyInput) -> Decision {
        wrappedLength = nil
        switch input {
        case .cursorMoved: reset(); return .pass
        case .backspace: return backspace()
        case .character(let c): return character(c)
        }
    }

    // Selected text + an opener: put the pair around it, cursor after the closer.
    // The selection is never retyped (so bold, links and colors stay):
    // Left jumps to its start, then Right steps over each character.
    static let maxWrapLength = 2000

    func wrap(_ c: Character, selectionLength n: Int) -> Decision? {
        guard options.wrap, n > 0, n <= PairEngine.maxWrapLength else { return nil }
        let o = options
        let pair: (String, String)
        switch c {
        case "(" where o.parens: pair = ("(", ")")
        case "[" where o.brackets: pair = ("[", "]")
        case "{" where o.braces: pair = ("{", "}")
        case "\"" where o.doubleQuotes: pair = o.style.double
        case "`" where o.backticks: pair = ("`", "`")
        default: return nil
        }
        reset()
        wrappedLength = n
        return .replace([.left, .text(pair.0)] + Array(repeating: Output.right, count: n) + [.text(pair.1)])
    }

    static func isOpener(_ c: Character) -> Bool { "([{\"`".contains(c) }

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
        case "(" where options.parens:
            // A sad face :( ;( =( is not a bracket, and chat apps turn it into an emoji.
            if let l = lastChar, ":;=".contains(l) { return typed(c) }
            return pair("(", ")")
        case "[" where options.brackets: return pair("[", "]")
        case "{" where options.braces: return pair("{", "}")
        case ")", "]", "}":
            if top == String(c) { return stepOver() }
        case "\"" where options.doubleQuotes:
            let q = style.double
            if top == q.close { return stepOver() }
            if afterWord() { return style == .straight ? typed(c) : insert(q.close) }
            return pair(q.open, q.close)
        case "`" where options.backticks:
            if top == "`" { return stepOver() }
            // After a word, or a third backtick for a code block (```), just type it.
            if afterWord() || lastChar == "`" { return typed(c) }
            return pair("`", "`")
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
        return (".,!?;:)]}%'" + s.double.close).contains(c)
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
