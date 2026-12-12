// The menu bar icon: the app icon's curly quotes and cursor, in one colour.
// Drawn as a template image, so macOS makes it black or white to suit the menu bar.

import AppKit
import CoreText

enum MenuBarIcon {
    static func make() -> NSImage {
        let size = NSSize(width: 17, height: 16) // about the size of the other menu bar icons
        let image = NSImage(size: size, flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.addPath(path(in: rect))
            ctx.setFillColor(CGColor(gray: 0, alpha: 1))
            ctx.fillPath()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Pairs"
        return image
    }

    private static func path(in box: CGRect) -> CGPath {
        let cursorH: CGFloat = 11, cursorW: CGFloat = 1.0, gap: CGFloat = 1.6
        let font = CTFontCreateWithName("Georgia" as CFString, 17, nil) // regular weight, thin like its neighbours
        let open = glyph("“", font), close = glyph("”", font)
        let ob = open.boundingBox, cb = close.boundingBox
        let qy = box.midY + cursorH * 0.16 // quotes beside the upper half of the cursor, like the app icon

        let path = CGMutablePath()
        path.addPath(open, transform: CGAffineTransform(translationX: box.midX - gap - ob.maxX, y: qy - ob.midY))
        path.addPath(close, transform: CGAffineTransform(translationX: box.midX + gap - cb.minX, y: qy - cb.midY))
        // Square-ended cursor.
        path.addRect(CGRect(x: box.midX - cursorW / 2, y: box.midY - cursorH / 2, width: cursorW, height: cursorH))
        return path
    }

    private static func glyph(_ s: String, _ font: CTFont) -> CGPath {
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font]))
        let path = CGMutablePath()
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            let n = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: n)
            var points = [CGPoint](repeating: .zero, count: n)
            CTRunGetGlyphs(run, CFRange(location: 0, length: n), &glyphs)
            CTRunGetPositions(run, CFRange(location: 0, length: n), &points)
            for i in 0..<n {
                if let g = CTFontCreatePathForGlyph(font, glyphs[i], nil) {
                    path.addPath(g, transform: CGAffineTransform(translationX: points[i].x, y: points[i].y))
                }
            }
        }
        return path
    }
}
