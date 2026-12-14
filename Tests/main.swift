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

print(failures == 0 ? "All engine tests passed." : "\(failures) engine test(s) failed.")
exit(failures == 0 ? 0 : 1)
