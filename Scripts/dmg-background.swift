// Draws the background of the DMG window: white, with an arrow from the app to Applications.
// Run: swift Scripts/dmg-background.swift, then the tiffutil line it prints (makes Resources/dmg-background.tiff).
// The window is 600 x 380 points; the icons sit at x 160 and x 440, y 170 (from the top).
import AppKit

let width: CGFloat = 600, height: CGFloat = 380

func draw(scale: CGFloat, to path: String) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: width, height: height)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    NSColor.white.setFill()
    NSRect(x: 0, y: 0, width: width, height: height).fill()

    // Arrow between the two icons (AppKit y runs upward, so y 170 from the top is height - 170).
    let y = height - 170
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 250, y: y))
    arrow.line(to: NSPoint(x: 350, y: y))
    arrow.move(to: NSPoint(x: 336, y: y + 12))
    arrow.line(to: NSPoint(x: 351, y: y))
    arrow.line(to: NSPoint(x: 336, y: y - 12))
    arrow.lineWidth = 3
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    NSColor(white: 0.15, alpha: 1).setStroke()
    arrow.stroke()

    // Hint under the icons.
    let text = "Drag Pairs to Applications" as NSString
    let font = NSFont(name: "Times New Roman", size: 17) ?? NSFont.systemFont(ofSize: 15)
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor(white: 0.45, alpha: 1)]
    let size = text.size(withAttributes: attrs)
    text.draw(at: NSPoint(x: (width - size.width) / 2, y: 48), withAttributes: attrs)

    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

draw(scale: 1, to: "build/dmg-background.png")
draw(scale: 2, to: "build/dmg-background@2x.png")
print("Wrote build/dmg-background.png and @2x.png; combine: tiffutil -cathidpicheck build/dmg-background.png build/dmg-background@2x.png -out Resources/dmg-background.tiff")
