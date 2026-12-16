import Cocoa

let iconsetPath = CommandLine.arguments.dropFirst().first ?? "AppIcon.iconset"
let fm = FileManager.default
try? fm.removeItem(atPath: iconsetPath)
try fm.createDirectory(atPath: iconsetPath, withIntermediateDirectories: true)

func renderIcon(size: Int) -> Data? {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: s, height: s)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let ctx = NSGraphicsContext.current!.cgContext
    ctx.clear(CGRect(x: 0, y: 0, width: s, height: s))

    // macOS icon padding (~10% inset) and squircle-like rounded rect
    let inset = s * 0.085
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = rect.width * 0.225
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

    // Subtle drop shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.02), blur: s * 0.04, color: NSColor.black.withAlphaComponent(0.22).cgColor)
    ctx.addPath(path)
    ctx.setFillColor(NSColor(calibratedRed: 5/255, green: 150/255, blue: 105/255, alpha: 1).cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    // Gradient fill (#10B981 top -> #047857 bottom)
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    let colors = [
        NSColor(calibratedRed: 16/255, green: 185/255, blue: 129/255, alpha: 1).cgColor,
        NSColor(calibratedRed: 5/255, green: 150/255, blue: 105/255, alpha: 1).cgColor,
        NSColor(calibratedRed: 4/255, green: 120/255, blue: 87/255, alpha: 1).cgColor
    ] as CFArray
    let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.0, 0.55, 1.0])!
    ctx.drawLinearGradient(
        grad,
        start: CGPoint(x: s / 2, y: rect.maxY),
        end: CGPoint(x: s / 2, y: rect.minY),
        options: []
    )

    // Subtle top gloss highlight
    let glossRect = CGRect(x: rect.minX, y: rect.midY, width: rect.width, height: rect.height / 2)
    let glossColors = [
        NSColor.white.withAlphaComponent(0.18).cgColor,
        NSColor.white.withAlphaComponent(0.0).cgColor
    ] as CFArray
    let glossGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glossColors, locations: [0.0, 1.0])!
    ctx.drawLinearGradient(
        glossGrad,
        start: CGPoint(x: s / 2, y: glossRect.maxY),
        end: CGPoint(x: s / 2, y: glossRect.minY),
        options: []
    )
    ctx.restoreGState()

    // Inner hairline border
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.22).cgColor)
    ctx.setLineWidth(max(1.0, s * 0.012))
    ctx.strokePath()
    ctx.restoreGState()

    // Three subtle bucket bars at bottom (representing 500 kcal buckets)
    let barAreaW = rect.width * 0.62
    let barGap = rect.width * 0.045
    let barW = (barAreaW - barGap * 2) / 3
    let barH = rect.height * 0.085
    let barY = rect.minY + rect.height * 0.165
    let barStartX = (s - barAreaW) / 2
    for i in 0..<3 {
        let bx = barStartX + CGFloat(i) * (barW + barGap)
        let bRect = CGRect(x: bx, y: barY, width: barW, height: barH)
        let bPath = CGPath(roundedRect: bRect, cornerWidth: barH / 2, cornerHeight: barH / 2, transform: nil)
        ctx.addPath(bPath)
        let alpha: CGFloat = i < 2 ? 0.92 : 0.42
        ctx.setFillColor(NSColor.white.withAlphaComponent(alpha).cgColor)
        ctx.fillPath()
    }

    // Main "500" label
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let font = NSFont.systemFont(ofSize: rect.height * 0.36, weight: .heavy)
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: NSColor.white,
        .paragraphStyle: paragraph,
        .kern: -s * 0.01
    ]
    let str = NSAttributedString(string: "500", attributes: attrs)
    let textSize = str.size()
    let textRect = CGRect(
        x: rect.minX,
        y: rect.minY + rect.height * 0.34,
        width: rect.width,
        height: textSize.height
    )
    str.draw(in: textRect)

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (name, px) in specs {
    if let data = renderIcon(size: px) {
        let outURL = URL(fileURLWithPath: iconsetPath).appendingPathComponent(name)
        try data.write(to: outURL)
    }
}
