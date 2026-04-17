#!/usr/bin/env swift

import Cocoa

// Generate a full-color moon with craters app icon

func generateIcon(size: Int) -> NSImage {
    let s = CGFloat(size)
    let image = NSImage(size: NSSize(width: s, height: s))
    image.lockFocus()

    guard let ctx = NSGraphicsContext.current?.cgContext else {
        image.unlockFocus()
        return image
    }

    let center = CGPoint(x: s / 2, y: s / 2)
    let moonRadius = s * 0.33
    let padding = s * 0.08

    // Background: rounded rect with dark navy gradient
    let bgRect = CGRect(x: padding, y: padding, width: s - padding * 2, height: s - padding * 2)
    let cornerRadius = s * 0.22
    let bgPath = CGPath(roundedRect: bgRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

    // Dark space background gradient
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bgColors = [
        CGColor(red: 0.08, green: 0.08, blue: 0.18, alpha: 1.0),
        CGColor(red: 0.05, green: 0.05, blue: 0.12, alpha: 1.0),
    ]
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: bgColors as CFArray, locations: [0.0, 1.0]) {
        ctx.saveGState()
        ctx.addPath(bgPath)
        ctx.clip()
        ctx.drawLinearGradient(gradient,
                               start: CGPoint(x: s / 2, y: s - padding),
                               end: CGPoint(x: s / 2, y: padding),
                               options: [])
        ctx.restoreGState()
    }

    // Subtle stars in background
    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()
    let starPositions: [(CGFloat, CGFloat, CGFloat)] = [
        (0.2, 0.85, 1.2), (0.78, 0.9, 1.0), (0.15, 0.55, 0.8),
        (0.88, 0.65, 1.1), (0.35, 0.92, 0.7), (0.65, 0.88, 0.9),
        (0.12, 0.78, 0.6), (0.9, 0.82, 0.8), (0.5, 0.95, 0.7),
        (0.82, 0.45, 0.6), (0.18, 0.35, 0.5), (0.75, 0.2, 0.7),
    ]
    for (px, py, pr) in starPositions {
        let starX = padding + px * (s - padding * 2)
        let starY = padding + py * (s - padding * 2)
        let starR = pr * s * 0.006
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.7))
        ctx.addEllipse(in: CGRect(x: starX - starR, y: starY - starR, width: starR * 2, height: starR * 2))
        ctx.fillPath()
    }
    ctx.restoreGState()

    // Moon glow (soft radial behind the moon)
    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()
    let glowColors = [
        CGColor(red: 0.9, green: 0.88, blue: 0.7, alpha: 0.15),
        CGColor(red: 0.9, green: 0.88, blue: 0.7, alpha: 0.0),
    ]
    if let glowGradient = CGGradient(colorsSpace: colorSpace, colors: glowColors as CFArray, locations: [0.0, 1.0]) {
        ctx.drawRadialGradient(glowGradient,
                                startCenter: center, startRadius: moonRadius * 0.8,
                                endCenter: center, endRadius: moonRadius * 1.6,
                                options: [])
    }
    ctx.restoreGState()

    // Moon body: warm gradient
    let moonColors = [
        CGColor(red: 0.95, green: 0.93, blue: 0.82, alpha: 1.0),
        CGColor(red: 0.85, green: 0.82, blue: 0.68, alpha: 1.0),
    ]
    if let moonGradient = CGGradient(colorsSpace: colorSpace, colors: moonColors as CFArray, locations: [0.0, 1.0]) {
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - moonRadius, y: center.y - moonRadius,
                                  width: moonRadius * 2, height: moonRadius * 2))
        ctx.clip()
        ctx.drawLinearGradient(moonGradient,
                               start: CGPoint(x: center.x, y: center.y + moonRadius),
                               end: CGPoint(x: center.x, y: center.y - moonRadius),
                               options: [])
        ctx.restoreGState()
    }

    // Craters with subtle depth
    struct Crater {
        let x: CGFloat  // offset from center as fraction of moonRadius
        let y: CGFloat
        let r: CGFloat  // radius as fraction of moonRadius
    }

    let craters = [
        Crater(x: -0.35, y: 0.25, r: 0.22),
        Crater(x: 0.25, y: -0.2, r: 0.17),
        Crater(x: -0.1, y: -0.5, r: 0.14),
        Crater(x: 0.45, y: 0.35, r: 0.12),
        Crater(x: 0.15, y: 0.55, r: 0.10),
        Crater(x: -0.5, y: -0.15, r: 0.09),
        Crater(x: 0.35, y: -0.5, r: 0.08),
    ]

    for crater in craters {
        let cx = center.x + crater.x * moonRadius
        let cy = center.y + crater.y * moonRadius
        let cr = crater.r * moonRadius

        // Crater shadow (darker ring)
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - moonRadius, y: center.y - moonRadius,
                                  width: moonRadius * 2, height: moonRadius * 2))
        ctx.clip()

        let craterColors = [
            CGColor(red: 0.72, green: 0.70, blue: 0.58, alpha: 0.6),
            CGColor(red: 0.80, green: 0.78, blue: 0.65, alpha: 0.3),
        ]
        if let craterGradient = CGGradient(colorsSpace: colorSpace, colors: craterColors as CFArray, locations: [0.0, 1.0]) {
            ctx.addEllipse(in: CGRect(x: cx - cr, y: cy - cr, width: cr * 2, height: cr * 2))
            ctx.clip()
            ctx.drawRadialGradient(craterGradient,
                                    startCenter: CGPoint(x: cx - cr * 0.2, y: cy + cr * 0.2),
                                    startRadius: 0,
                                    endCenter: CGPoint(x: cx, y: cy),
                                    endRadius: cr,
                                    options: [])
        }
        ctx.restoreGState()

        // Crater rim highlight
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - moonRadius, y: center.y - moonRadius,
                                  width: moonRadius * 2, height: moonRadius * 2))
        ctx.clip()
        ctx.setStrokeColor(CGColor(red: 1, green: 0.98, blue: 0.9, alpha: 0.3))
        ctx.setLineWidth(s * 0.003)
        ctx.addEllipse(in: CGRect(x: cx - cr, y: cy - cr, width: cr * 2, height: cr * 2))
        ctx.strokePath()
        ctx.restoreGState()
    }

    // Moon edge shadow (subtle 3D effect)
    let edgeShadowColors = [
        CGColor(red: 0, green: 0, blue: 0, alpha: 0.0),
        CGColor(red: 0, green: 0, blue: 0, alpha: 0.2),
    ]
    if let edgeGradient = CGGradient(colorsSpace: colorSpace, colors: edgeShadowColors as CFArray, locations: [0.0, 1.0]) {
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - moonRadius, y: center.y - moonRadius,
                                  width: moonRadius * 2, height: moonRadius * 2))
        ctx.clip()
        ctx.drawRadialGradient(edgeGradient,
                                startCenter: CGPoint(x: center.x + moonRadius * 0.15, y: center.y + moonRadius * 0.15),
                                startRadius: moonRadius * 0.5,
                                endCenter: center,
                                endRadius: moonRadius * 1.05,
                                options: [])
        ctx.restoreGState()
    }

    image.unlockFocus()
    return image
}

// Generate iconset
let iconsetPath = "Resources/Nocturne.iconset"
let fm = FileManager.default

// Remove old iconset if exists
try? fm.removeItem(atPath: iconsetPath)
try fm.createDirectory(atPath: iconsetPath, withIntermediateDirectories: true)

// Required sizes for .icns
let sizes: [(String, Int)] = [
    ("icon_16x16", 16),
    ("icon_16x16@2x", 32),
    ("icon_32x32", 32),
    ("icon_32x32@2x", 64),
    ("icon_128x128", 128),
    ("icon_128x128@2x", 256),
    ("icon_256x256", 256),
    ("icon_256x256@2x", 512),
    ("icon_512x512", 512),
    ("icon_512x512@2x", 1024),
]

for (name, size) in sizes {
    let icon = generateIcon(size: size)
    guard let tiff = icon.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:]) else {
        print("Failed to generate \(name)")
        continue
    }
    let path = "\(iconsetPath)/\(name).png"
    try png.write(to: URL(fileURLWithPath: path))
    print("Generated \(name) (\(size)x\(size))")
}

print("\nConverting to .icns...")
let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", iconsetPath, "-o", "Resources/Nocturne.icns"]
try process.run()
process.waitUntilExit()

if process.terminationStatus == 0 {
    print("Icon created at Resources/Nocturne.icns")
    // Clean up iconset
    try? fm.removeItem(atPath: iconsetPath)
} else {
    print("iconutil failed with status \(process.terminationStatus)")
}
