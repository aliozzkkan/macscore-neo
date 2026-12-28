import AppKit

// Finder supplies the draggable icons and their labels. Coordinates here are in points.
let canvas = NSSize(width: 690, height: 396)
let ice = NSColor(srgbRed: 0.898, green: 0.918, blue: 0.945, alpha: 1)
let ink = NSColor(srgbRed: 0.153, green: 0.216, blue: 0.318, alpha: 1)
let blue = NSColor(srgbRed: 0.188, green: 0.373, blue: 0.871, alpha: 1)
let shade = NSColor(srgbRed: 0.57, green: 0.64, blue: 0.74, alpha: 1)

func shadow(_ path: NSBezierPath, _ color: NSColor, _ x: CGFloat, _ y: CGFloat, blur: CGFloat) {
    NSGraphicsContext.saveGraphicsState()
    let s = NSShadow()
    s.shadowOffset = NSSize(width: x, height: y)
    s.shadowBlurRadius = blur
    s.shadowColor = color
    s.set()
    ice.setFill()
    path.fill()
    NSGraphicsContext.restoreGraphicsState()
}

func disc(_ x: CGFloat) {
    let center = NSPoint(x: x, y: canvas.height - 185)
    func ring(_ r: CGFloat) -> NSBezierPath {
        NSBezierPath(ovalIn: NSRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
    }
    let face = ring(74)
    shadow(face, .white, -9, 10, blur: 15)
    shadow(face, shade.withAlphaComponent(0.53), 9, -9, blur: 16)
    NSGradient(starting: .white, ending: shade.withAlphaComponent(0.5))!.draw(in: face, angle: -48)
    NSGradient(starting: NSColor(white: 0.985, alpha: 1), ending: ice.shadow(withLevel: 0.035)!)!
        .draw(in: ring(72.5), angle: -48)
    NSGradient(starting: shade.withAlphaComponent(0.7), ending: .white)!.draw(in: ring(64), angle: -48)
    NSGradient(starting: ice.shadow(withLevel: 0.06)!, ending: ice.highlight(withLevel: 0.36)!)!
        .draw(in: ring(62), angle: -48)
}

func centered(_ text: NSAttributedString, top: CGFloat) {
    let size = text.size()
    text.draw(at: NSPoint(x: round((canvas.width - size.width) / 2),
                          y: round(canvas.height - top - size.height / 2)))
}

func artwork() {
    let bounds = NSRect(origin: .zero, size: canvas)
    NSGradient(starting: NSColor(srgbRed: 0.942, green: 0.957, blue: 0.978, alpha: 1), ending: NSColor(srgbRed: 0.867, green: 0.899, blue: 0.939, alpha: 1))!
        .draw(in: bounds, angle: -50)
    let font = NSFont.systemFont(ofSize: 33, weight: .bold)
    let rounded = NSFont(descriptor: font.fontDescriptor.withDesign(.rounded)!, size: 33)!
    let title = NSMutableAttributedString(string: "MacScore ", attributes: [.font: rounded, .foregroundColor: ink])
    title.append(NSAttributedString(string: "Neo", attributes: [.font: rounded, .foregroundColor: blue]))
    centered(title, top: 49)
    disc(165)
    disc(525)

    // The heartbeat from the product icon becomes a drag direction.
    let pulse = NSBezierPath()
    pulse.lineWidth = 7
    pulse.lineCapStyle = .round
    pulse.lineJoinStyle = .round
    let y = canvas.height - 185
    pulse.move(to: NSPoint(x: 280, y: y))
    for (x, dy) in [(305, 0), (318, 27), (337, -24), (350, 0), (410, 0)] {
        pulse.line(to: NSPoint(x: CGFloat(x), y: y + CGFloat(dy)))
    }
    pulse.move(to: NSPoint(x: 388, y: y + 21))
    pulse.line(to: NSPoint(x: 410, y: y))
    pulse.line(to: NSPoint(x: 388, y: y - 21))
    NSGraphicsContext.saveGraphicsState()
    let glow = NSShadow()
    glow.shadowColor = blue.withAlphaComponent(0.26)
    glow.shadowOffset = NSSize(width: 1, height: -3)
    glow.shadowBlurRadius = 5
    glow.set()
    blue.setStroke()
    pulse.stroke()
    NSGraphicsContext.restoreGraphicsState()

    for x in [68, 486] {
        NSColor.white.withAlphaComponent(0.8).setFill()
        NSRect(x: x, y: 58, width: 136, height: 1).fill()
        shade.withAlphaComponent(0.4).setFill()
        NSRect(x: x, y: 59, width: 136, height: 1).fill()
    }
    centered(NSAttributedString(string: "macOS 13+    ·    Apple Silicon & Intel",
        attributes: [.font: NSFont.systemFont(ofSize: 14, weight: .medium),
                     .foregroundColor: ink.withAlphaComponent(0.8)]), top: 337)
}

for scale in [1, 2] {
    let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(canvas.width) * scale,
        pixelsHigh: Int(canvas.height) * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
        isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    image.size = canvas
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
    artwork()
    NSGraphicsContext.restoreGraphicsState()
    let name = scale == 1 ? "background.png" : "background@2x.png"
    let file = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(name)
    try image.representation(using: .png, properties: [:])!.write(to: file)
}
