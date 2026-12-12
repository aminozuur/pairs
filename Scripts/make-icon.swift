// Draws the app icon: a cream card with a hard shadow, curly quotes and a cursor.
// Usage: swift Scripts/make-icon.swift out.png

import AppKit

let size: CGFloat = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// macOS icon grid: 824 x 824 body, centred, corner radius about 185.
let body = NSRect(x: 100, y: 120, width: 800, height: 800)
let radius: CGFloat = 180
let ink = NSColor(srgbRed: 0.08, green: 0.08, blue: 0.09, alpha: 1)

// Hard shadow, offset down-right.
ink.setFill()
NSBezierPath(roundedRect: body.offsetBy(dx: 24, dy: -24), xRadius: radius, yRadius: radius).fill()

// Card.
let card = NSBezierPath(roundedRect: body, xRadius: radius, yRadius: radius)
NSColor(srgbRed: 1.0, green: 0.97, blue: 0.86, alpha: 1).setFill()
card.fill()
card.lineWidth = 22
ink.setStroke()
card.stroke()

// Quotes.
let font = NSFont(name: "Georgia-Bold", size: 560) ?? NSFont.boldSystemFont(ofSize: 560)
let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: ink]
func draw(_ s: String, centerX: CGFloat) {
    let str = NSAttributedString(string: s, attributes: attrs)
    let w = str.size().width
    str.draw(at: NSPoint(x: centerX - w / 2, y: 62))
}
draw("“", centerX: 330)
draw("”", centerX: 690)

// Text cursor between them.
NSColor(srgbRed: 0.16, green: 0.45, blue: 1.0, alpha: 1).setFill()
NSBezierPath(roundedRect: NSRect(x: 497, y: 300, width: 30, height: 420), xRadius: 8, yRadius: 8).fill()

NSGraphicsContext.restoreGraphicsState()
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
