import AppKit
import CoreGraphics

let size = CGSize(width: 1024, height: 1024)
let colorSpace = CGColorSpaceCreateDeviceRGB()

guard let ctx = CGContext(
    data: nil,
    width: Int(size.width),
    height: Int(size.height),
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fatalError("Failed to create CGContext")
}

// Clear background
ctx.clear(CGRect(origin: .zero, size: size))

// macOS icon safe inset (approx 100px padding on 1024 canvas -> 824x824 squircle)
let inset: CGFloat = 100
let iconRect = CGRect(x: inset, y: inset, width: size.width - inset * 2, height: size.height - inset * 2)
let cornerRadius: CGFloat = 185

let roundedPath = CGPath(roundedRect: iconRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

// Subtle drop shadow under the icon plate
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 32, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.28))
ctx.addPath(roundedPath)
ctx.setFillColor(CGColor(red: 0.08, green: 0.38, blue: 0.92, alpha: 1.0))
ctx.fillPath()
ctx.restoreGState()

// Clip to rounded rect for background gradient & sheen
ctx.saveGState()
ctx.addPath(roundedPath)
ctx.clip()

// Rich sky-to-cobalt gradient
let gradColors = [
    CGColor(red: 0.14, green: 0.68, blue: 0.98, alpha: 1.0), // bright cyan-blue top
    CGColor(red: 0.09, green: 0.36, blue: 0.90, alpha: 1.0), // vibrant cobalt mid
    CGColor(red: 0.13, green: 0.18, blue: 0.56, alpha: 1.0)  // deep indigo bottom
] as CFArray
let gradLocations: [CGFloat] = [0.0, 0.55, 1.0]
if let gradient = CGGradient(colorsSpace: colorSpace, colors: gradColors, locations: gradLocations) {
    ctx.drawLinearGradient(
        gradient,
        start: CGPoint(x: size.width / 2, y: iconRect.maxY),
        end: CGPoint(x: size.width / 2, y: iconRect.minY),
        options: []
    )
}

// Soft top radial highlight for subtle depth
let highlightColors = [
    CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.26),
    CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.0)
] as CFArray
if let radial = CGGradient(colorsSpace: colorSpace, colors: highlightColors, locations: [0.0, 1.0]) {
    ctx.drawRadialGradient(
        radial,
        startCenter: CGPoint(x: size.width * 0.5, y: iconRect.maxY - 60),
        startRadius: 0,
        endCenter: CGPoint(x: size.width * 0.5, y: iconRect.maxY - 120),
        endRadius: 520,
        options: [.drawsBeforeStartLocation]
    )
}

// Inner subtle rim border
ctx.addPath(roundedPath)
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.22))
ctx.setLineWidth(8)
ctx.strokePath()

// Draw crisp speedometer/dial arc + wind/bolt emblem in center
let center = CGPoint(x: size.width / 2, y: size.height / 2 - 20)

// Outer subtle gauge arc (from 210 deg to -30 deg)
ctx.saveGState()
ctx.setLineCap(.round)
ctx.setLineWidth(38)
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.22))
ctx.addArc(center: center, radius: 245, startAngle: CGFloat.pi * 1.15, endAngle: -CGFloat.pi * 0.15, clockwise: true)
ctx.strokePath()

// Active high-speed arc segment (cyan-white glow)
ctx.setShadow(offset: .zero, blur: 20, color: CGColor(red: 0.6, green: 0.92, blue: 1.0, alpha: 0.65))
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.95))
ctx.addArc(center: center, radius: 245, startAngle: CGFloat.pi * 1.15, endAngle: CGFloat.pi * 0.18, clockwise: true)
ctx.strokePath()
ctx.restoreGState()

// Draw stylized wind / speed lines + needle / bolt in the center
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: CGColor(red: 0.04, green: 0.12, blue: 0.35, alpha: 0.45))

// Crisp lightning bolt in center
let bolt = CGMutablePath()
bolt.move(to: CGPoint(x: center.x + 28, y: center.y + 150))
bolt.addLine(to: CGPoint(x: center.x - 92, y: center.y - 12))
bolt.addLine(to: CGPoint(x: center.x - 8, y: center.y - 12))
bolt.addLine(to: CGPoint(x: center.x - 42, y: center.y - 155))
bolt.addLine(to: CGPoint(x: center.x + 92, y: center.y + 14))
bolt.addLine(to: CGPoint(x: center.x + 6, y: center.y + 14))
bolt.closeSubpath()

ctx.addPath(bolt)
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.98))
ctx.fillPath()
ctx.restoreGState()

// Subtle 3 horizontal air/tune pills below center
let pillY = center.y - 215
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.55))
let pill1 = CGPath(roundedRect: CGRect(x: center.x - 95, y: pillY, width: 110, height: 18), cornerWidth: 9, cornerHeight: 9, transform: nil)
ctx.addPath(pill1)
ctx.fillPath()

ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.9))
let pill2 = CGPath(roundedRect: CGRect(x: center.x + 30, y: pillY, width: 65, height: 18), cornerWidth: 9, cornerHeight: 9, transform: nil)
ctx.addPath(pill2)
ctx.fillPath()

ctx.restoreGState()

guard let cgImage = ctx.makeImage() else {
    fatalError("Failed to create CGImage")
}

let rep = NSBitmapImageRep(cgImage: cgImage)
guard let pngData = rep.representation(using: .png, properties: [:]) else {
    fatalError("Failed to encode PNG")
}

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon-1024.png"
try pngData.write(to: URL(fileURLWithPath: outPath))
print("Wrote \(outPath)")

// Also write a valid macOS .icns bundle directly with standard PNG chunks
func renderPNG(from source: CGImage, pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixels, height: pixels)
    NSGraphicsContext.saveGraphicsState()
    let nsCtx = NSGraphicsContext(bitmapImageRep: rep)!
    nsCtx.imageInterpolation = .high
    NSGraphicsContext.current = nsCtx
    let img = NSImage(cgImage: source, size: NSSize(width: pixels, height: pixels))
    img.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let icnsSpecs: [(String, Int)] = [
    ("icp4", 16),
    ("ic11", 32),
    ("icp5", 32),
    ("ic12", 64),
    ("ic07", 128),
    ("ic13", 256),
    ("ic08", 256),
    ("ic14", 512),
    ("ic09", 512),
    ("ic10", 1024)
]

var body = Data()
for (fourCC, px) in icnsSpecs {
    let chunkPNG = (px == 1024) ? pngData : renderPNG(from: cgImage, pixels: px)
    var typeBytes = Array(fourCC.utf8)
    var chunkLen = UInt32(8 + chunkPNG.count).bigEndian
    body.append(contentsOf: typeBytes)
    withUnsafeBytes(of: &chunkLen) { body.append(contentsOf: $0) }
    body.append(chunkPNG)
}

var icnsData = Data()
icnsData.append(contentsOf: Array("icns".utf8))
var totalLen = UInt32(8 + body.count).bigEndian
withUnsafeBytes(of: &totalLen) { icnsData.append(contentsOf: $0) }
icnsData.append(body)

let icnsPath = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "AppIcon.icns"
try icnsData.write(to: URL(fileURLWithPath: icnsPath))
print("Wrote \(icnsPath) (\(icnsData.count) bytes)")

