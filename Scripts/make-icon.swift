// Draws the app icon ("Ink"): white curly quotes on black, a blue text cursor between them.
// Usage: swift Scripts/make-icon.swift Resources/icon-1024.png

import AppKit
import CoreText

let canvas: CGFloat = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(canvas), pixelsHigh: Int(canvas),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func glyphPath(_ s: String, _ font: CTFont) -> CGPath {
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font]))
    let path = CGMutablePath()
    for run in CTLineGetGlyphRuns(line) as! [CTRun] {
        let n = CTRunGetGlyphCount(run)
        var g = [CGGlyph](repeating: 0, count: n), p = [CGPoint](repeating: .zero, count: n)
        CTRunGetGlyphs(run, CFRange(location: 0, length: n), &g)
        CTRunGetPositions(run, CFRange(location: 0, length: n), &p)
        for i in 0..<n {
            if let gp = CTFontCreatePathForGlyph(font, g[i], nil) {
                path.addPath(gp, transform: CGAffineTransform(translationX: p[i].x, y: p[i].y))
            }
        }
    }
    return path
}

func moved(_ p: CGPath, _ dx: CGFloat, _ dy: CGFloat) -> CGPath {
    var t = CGAffineTransform(translationX: dx, y: dy)
    return p.copy(using: &t)!
}

// macOS icon grid: an 824 pt body centred on the 1024 canvas, a little above centre for the shadow.
let S: CGFloat = 824
let body = CGRect(x: (canvas - S) / 2, y: (canvas - S) / 2 + 10, width: S, height: S)
let bodyPath = CGPath(roundedRect: body, cornerWidth: S * 0.225, cornerHeight: S * 0.225, transform: nil)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: CGColor(gray: 0, alpha: 0.3))
ctx.addPath(bodyPath)
ctx.setFillColor(color(0x121214))
ctx.fillPath()
ctx.restoreGState()

// Cursor in the exact centre; quotes beside its upper half, like text on a line.
let cursorH = S * 0.38, cursorW = S * 0.042
let quoteSize: CGFloat = 0.66
let gap = S * (0.075 + (quoteSize - 0.5) * 0.12)
let font = CTFontCreateWithName("Georgia-Bold" as CFString, S * quoteSize, nil)
let open = glyphPath("“", font), close = glyphPath("”", font)
let ob = open.boundingBox, cb = close.boundingBox
let qy = body.midY + cursorH * 0.16

ctx.addPath(moved(open, body.midX - gap - ob.maxX, qy - ob.midY))
ctx.addPath(moved(close, body.midX + gap - cb.minX, qy - cb.midY))
ctx.setFillColor(CGColor(gray: 1, alpha: 1))
ctx.fillPath()

ctx.addPath(CGPath(roundedRect: CGRect(x: body.midX - cursorW / 2, y: body.midY - cursorH / 2,
                                       width: cursorW, height: cursorH),
                   cornerWidth: cursorW / 2, cornerHeight: cursorW / 2, transform: nil))
ctx.setFillColor(color(0x2F6BFF))
ctx.fillPath()

NSGraphicsContext.restoreGraphicsState()
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
