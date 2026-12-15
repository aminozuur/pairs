// Engine tests: replay keys into a fake text field and check the result.
// "⌫" = Backspace, "→" = right arrow. "|" in the result is the cursor.

import Foundation

func type(_ keys: String, _ options: PairOptions = PairOptions()) -> String {
    let engine = PairEngine()
    engine.options = options
    var text: [Character] = []
    var cursor = 0

    func apply(_ out: Output) {
        switch out {
        case .text(let s): text.insert(contentsOf: s, at: cursor); cursor += s.count
        case .left: cursor = max(0, cursor - 1)
        case .right: cursor = min(text.count, cursor + 1)
        case .backspace: if cursor > 0 { text.remove(at: cursor - 1); cursor -= 1 }
        case .forwardDelete: if cursor < text.count { text.remove(at: cursor) }
        case .selectRight: cursor = min(text.count, cursor + 1)
        }
    }

    for k in keys {
        switch k {
        case "⌫":
            if case .replace(let outs) = engine.handle(.backspace) { outs.forEach(apply) } else { apply(.backspace) }
        case "→":
            _ = engine.handle(.cursorMoved)
            apply(.right)
        default:
            if case .replace(let outs) = engine.handle(.character(k)) { outs.forEach(apply) } else { apply(.text(String(k))) }
        }
    }
    text.insert("|", at: cursor)
    return String(text)
}

var failures = 0
func check(_ keys: String, _ expected: String, _ options: PairOptions = PairOptions(), _ line: Int = #line) {
    let got = type(keys, options)
    if got != expected {
        failures += 1
        print("FAIL line \(line): typed \(keys)  got \(got)  expected \(expected)")
    }
}

var straight = PairOptions(); straight.style = .straight
var german = PairOptions(); german.style = .german
var french = PairOptions(); french.style = .french
var noParens = PairOptions(); noParens.parens = false
var noQuotes = PairOptions(); noQuotes.doubleQuotes = false

check("f(x", "f(x|)")
check("f(x)", "f(x)|")
check("(⌫", "|")
check("(ab⌫⌫⌫", "|")
check("((⌫⌫", "|")
check("((a))", "((a))|")
check("[{(\"x\")}]", "[{(“x”)}]|")
check("(a)⌫", "(a|")
check("(a→)", "(a))|")
check("\"hi\"", "“hi”|")
check("x\"", "x”|")
check("don't", "don't|")
check("'ok'", "'ok'|")
check("he said \"don't\".", "he said “don't”.|")
check("\"hi\" don't", "\"hi\" don't|", straight)
check("(\"a\")", "(\"a\")|", straight)
check("\"hallo\" 'x'", "„hallo“ 'x'|", german)
check("\"oui\"", "«oui»|", french)
check("(a)", "(a)|", noParens)
check("[a]", "[a]|", noParens)
check("\"a\" 'b'", "\"a\" 'b'|", noQuotes)
check(":(", ":(|")
check("ok ;(", "ok ;(|")
check("=(", "=(|")
check("a (b", "a (b|)")
check("`x", "`x|`")
check("`x`", "`x`|")
check("`⌫", "|")
check("```", "```|")
check("a`", "a`|")
var noTicks = PairOptions(); noTicks.backticks = false
check("`x`", "`x`|", noTicks)

// Selection wrapping: Left (to the selection start), opener, Right × n, closer.
func wrapped(_ c: Character, _ word: String, _ options: PairOptions = PairOptions()) -> String? {
    let engine = PairEngine(); engine.options = options
    guard case .replace(let outs) = engine.wrap(c, selectionLength: word.count) else { return nil }
    var text = Array("a " + word + " b"), cursor = 2 + word.count // macOS Left: collapse to start
    var first = true
    for out in outs {
        switch out {
        case .left where first: cursor = 2
        case .left: cursor -= 1
        case .right: cursor += 1
        case .text(let s): text.insert(contentsOf: s, at: cursor); cursor += s.count
        default: break
        }
        first = false
    }
    text.insert("|", at: cursor)
    return String(text)
}
func checkWrap(_ c: Character, _ word: String, _ expected: String?, _ options: PairOptions = PairOptions(), _ line: Int = #line) {
    let got = wrapped(c, word, options)
    if got != expected { print("FAIL line \(line): wrap \(c) \(word) → \(got ?? "nil"), expected \(expected ?? "nil")"); failures += 1 }
}
checkWrap("(", "hello", "a (hello)| b")
checkWrap("[", "hi there", "a [hi there]| b")
checkWrap("\"", "hey", "a “hey”| b")
checkWrap("\"", "hey", "a \"hey\"| b", straight)
checkWrap("`", "x", "a `x`| b")
checkWrap("(", "hello", nil, noParens)
checkWrap("(", "", nil)
var noWrap = PairOptions(); noWrap.wrap = false
checkWrap("(", "hello", nil, noWrap)
checkWrap("(", String(repeating: "a", count: 2001), nil)

// Cmd+Z right after a wrap: marks gone, the text selected again ([ ] = selection).
func undone(_ c: Character, _ word: String, keyBetween: KeyInput? = nil) -> String? {
    let engine = PairEngine()
    guard case .replace(let w) = engine.wrap(c, selectionLength: word.count) else { return nil }
    var text = Array("a " + word + " b"), cursor = 2, anchor: Int? = nil
    func apply(_ out: Output) {
        switch out {
        case .text(let s): text.insert(contentsOf: s, at: cursor); cursor += s.count
        case .left: cursor -= 1
        case .right: cursor += 1
        case .backspace: text.remove(at: cursor - 1); cursor -= 1
        case .selectRight: if anchor == nil { anchor = cursor }; cursor += 1
        default: break
        }
    }
    w.dropFirst().forEach(apply) // the first Left only collapses the selection to its start
    if let k = keyBetween { _ = engine.handle(k) }
    guard case .replace(let u)? = engine.undoWrap() else { return nil }
    u.forEach(apply)
    if let a = anchor { text.insert("]", at: cursor); text.insert("[", at: a) }
    return String(text)
}
func checkUndo(_ c: Character, _ word: String, _ expected: String?, keyBetween: KeyInput? = nil, _ line: Int = #line) {
    let got = undone(c, word, keyBetween: keyBetween)
    if got != expected { print("FAIL line \(line): undo \(c) \(word) → \(got ?? "nil"), expected \(expected ?? "nil")"); failures += 1 }
}
checkUndo("\"", "world", "a [world] b")
checkUndo("(", "hi there", "a [hi there] b")
checkUndo("(", "x", nil, keyBetween: .character("y"))
checkUndo("(", "x", nil, keyBetween: .cursorMoved)

print(failures == 0 ? "All engine tests passed." : "\(failures) engine test(s) failed.")
exit(failures == 0 ? 0 : 1)
