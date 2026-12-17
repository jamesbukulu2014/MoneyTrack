import AppKit
import CoreText

let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    let r = CGFloat((hex >> 16) & 0xFF) / 255
    let g = CGFloat((hex >> 8) & 0xFF) / 255
    let b = CGFloat(hex & 0xFF) / 255
    return NSColor(srgbRed: r, green: g, blue: b, alpha: alpha)
}

func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func drawMark(ctx: CGContext, side: CGFloat, roundTile: Bool) {
    let s = side
    ctx.saveGState()
    if roundTile {
        ctx.addPath(rounded(CGRect(x: 0, y: 0, width: s, height: s), s * 0.23))
        ctx.clip()
    }

    let space = CGColorSpaceCreateDeviceRGB()
    let bg = [
        color(0x6AA0FF).cgColor,
        color(0x2457D6).cgColor,
        color(0x1B4FCB).cgColor,
    ] as CFArray
    let locations: [CGFloat] = [0, 0.55, 1]
    if let gradient = CGGradient(colorsSpace: space, colors: bg, locations: locations) {
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: s * 0.05, y: 0),
            end: CGPoint(x: s, y: s),
            options: []
        )
    }

    ctx.setFillColor(color(0xFFFFFF, 0.22).cgColor)
    ctx.fillEllipse(in: CGRect(x: -s * 0.05, y: -s * 0.18, width: s * 0.85, height: s * 0.5))

    ctx.setFillColor(color(0xFFFFFF, 0.85).cgColor)
    ctx.addPath(rounded(CGRect(x: s * 0.28, y: s * 0.22, width: s * 0.40, height: s * 0.15), s * 0.045))
    ctx.fillPath()

    ctx.setFillColor(NSColor.white.cgColor)
    ctx.addPath(rounded(CGRect(x: s * 0.18, y: s * 0.34, width: s * 0.64, height: s * 0.42), s * 0.09))
    ctx.fillPath()

    ctx.setFillColor(color(0x1E4EBE).cgColor)
    ctx.addPath(rounded(CGRect(x: s * 0.48, y: s * 0.46, width: s * 0.38, height: s * 0.155), s * 0.08))
    ctx.fillPath()

    ctx.setFillColor(NSColor.white.cgColor)
    ctx.fillEllipse(in: CGRect(x: s * 0.732, y: s * 0.509, width: s * 0.056, height: s * 0.056))

    let coin = CGPoint(x: s * 0.73, y: s * 0.27)
    let coinRadius = s * 0.118
    ctx.setFillColor(color(0x000000, 0.2).cgColor)
    ctx.fillEllipse(in: CGRect(
        x: coin.x - coinRadius,
        y: coin.y - coinRadius + s * 0.012,
        width: coinRadius * 2,
        height: coinRadius * 2
    ))
    let coinColors = [
        color(0xFFF1C2).cgColor,
        color(0xF6C445).cgColor,
        color(0xE09A16).cgColor,
    ] as CFArray
    let coinStops: [CGFloat] = [0.15, 0.62, 1]
    if let coinGradient = CGGradient(colorsSpace: space, colors: coinColors, locations: coinStops) {
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(
            x: coin.x - coinRadius,
            y: coin.y - coinRadius,
            width: coinRadius * 2,
            height: coinRadius * 2
        ))
        ctx.clip()
        ctx.drawRadialGradient(
            coinGradient,
            startCenter: CGPoint(x: coin.x - coinRadius * 0.35, y: coin.y - coinRadius * 0.35),
            startRadius: 0,
            endCenter: coin,
            endRadius: coinRadius * 1.15,
            options: []
        )
        ctx.restoreGState()
    }
    ctx.setStrokeColor(color(0xFFFFFF, 0.6).cgColor)
    ctx.setLineWidth(s * 0.012)
    ctx.strokeEllipse(in: CGRect(
        x: coin.x - coinRadius * 0.68,
        y: coin.y - coinRadius * 0.68,
        width: coinRadius * 1.36,
        height: coinRadius * 1.36
    ))
    ctx.restoreGState()
}

func writePNG(size: Int, roundTile: Bool, to url: URL) {
    guard let rep = NSBitmapImageRep(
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
    ) else { return }
    rep.size = NSSize(width: size, height: size)
    NSGraphicsContext.saveGraphicsState()
    let graphics = NSGraphicsContext(bitmapImageRep: rep)!
    graphics.imageInterpolation = .high
    NSGraphicsContext.current = graphics
    let ctx = graphics.cgContext
    ctx.translateBy(x: 0, y: CGFloat(size))
    ctx.scaleBy(x: 1, y: -1)
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    drawMark(ctx: ctx, side: CGFloat(size), roundTile: roundTile)
    NSGraphicsContext.restoreGraphicsState()
    let data = rep.representation(using: .png, properties: [:])!
    try! data.write(to: url)
}

func registerFont(_ name: String) {
    let url = root.appendingPathComponent("assets/fonts/\(name).ttf")
    CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
}

func featureGraphic() {
    let width = 1024
    let height = 500
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: width,
        pixelsHigh: height,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { return }
    NSGraphicsContext.saveGraphicsState()
    let graphics = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = graphics
    let ctx = graphics.cgContext
    ctx.saveGState()
    ctx.translateBy(x: 0, y: CGFloat(height))
    ctx.scaleBy(x: 1, y: -1)
    let space = CGColorSpaceCreateDeviceRGB()
    let colors = [color(0x1B4FCB).cgColor, color(0x3E7BF2).cgColor] as CFArray
    if let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) {
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: 0, y: CGFloat(height) / 2),
            end: CGPoint(x: CGFloat(width), y: CGFloat(height) / 2),
            options: []
        )
    }
    ctx.saveGState()
    ctx.translateBy(x: 92, y: 110)
    drawMark(ctx: ctx, side: 280, roundTile: true)
    ctx.restoreGState()
    ctx.restoreGState()

    registerFont("PlusJakartaSans-Bold")
    registerFont("PlusJakartaSans-Medium")
    let titleFont = NSFont(name: "PlusJakartaSans-Bold", size: 72) ?? NSFont.boldSystemFont(ofSize: 72)
    let subtitleFont = NSFont(name: "PlusJakartaSans-Medium", size: 26) ?? NSFont.systemFont(ofSize: 26)
    let title = NSAttributedString(
        string: "MoneyTrack",
        attributes: [
            .font: titleFont,
            .foregroundColor: NSColor.white,
            .kern: -1.1,
        ]
    )
    let subtitle = NSAttributedString(
        string: "Track your money. Control your future.",
        attributes: [
            .font: subtitleFont,
            .foregroundColor: color(0xFFFFFF, 0.84),
        ]
    )
    title.draw(at: NSPoint(x: 430, y: 268))
    subtitle.draw(at: NSPoint(x: 434, y: 214))
    NSGraphicsContext.restoreGraphicsState()

    let data = rep.representation(using: .png, properties: [:])!
    try! data.write(to: root.appendingPathComponent("store/feature_graphic_1024x500.png"))
}

let densities: [(String, Int)] = [
    ("mipmap-mdpi", 48),
    ("mipmap-hdpi", 72),
    ("mipmap-xhdpi", 96),
    ("mipmap-xxhdpi", 144),
    ("mipmap-xxxhdpi", 192),
]
for (folder, size) in densities {
    let url = root
        .appendingPathComponent("android/app/src/main/res/\(folder)/ic_launcher.png")
    writePNG(size: size, roundTile: false, to: url)
}
writePNG(size: 512, roundTile: false, to: root.appendingPathComponent("store/ic_launcher_512.png"))
featureGraphic()
print("wrote launcher and store artwork")
