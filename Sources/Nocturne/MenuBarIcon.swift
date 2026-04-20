import AppKit

enum MenuBarIcon {
    /// Full moon with craters — filled version for active state.
    static func moon(filled: Bool) -> NSImage {
        let size: CGFloat = 18
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            let ctx = NSGraphicsContext.current!.cgContext

            let center = CGPoint(x: size / 2, y: size / 2)
            let radius = size / 2 - 1

            if filled {
                // Filled moon body
                ctx.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius,
                                          width: radius * 2, height: radius * 2))
                ctx.fillPath()

                // Craters as cutouts (clear circles)
                ctx.setBlendMode(.clear)
                // Large crater: upper-left
                Self.drawCrater(ctx, x: center.x - 2.5, y: center.y + 2, radius: 2.2)
                // Medium crater: center-right
                Self.drawCrater(ctx, x: center.x + 2, y: center.y - 1.5, radius: 1.6)
                // Small crater: upper-center
                Self.drawCrater(ctx, x: center.x - 1, y: center.y - 3.5, radius: 1.3)
                // Tiny crater: lower-right
                Self.drawCrater(ctx, x: center.x + 3.5, y: center.y + 3, radius: 1.0)
            } else {
                // Outline moon
                ctx.setLineWidth(1.4)
                ctx.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius,
                                          width: radius * 2, height: radius * 2))
                ctx.strokePath()

                // Craters as small filled circles
                // Large crater: upper-left
                Self.drawCrater(ctx, x: center.x - 2.5, y: center.y + 2, radius: 1.5)
                // Medium crater: center-right
                Self.drawCrater(ctx, x: center.x + 2, y: center.y - 1.5, radius: 1.1)
                // Small crater: upper-center
                Self.drawCrater(ctx, x: center.x - 1, y: center.y - 3.5, radius: 0.9)
                // Tiny crater: lower-right
                Self.drawCrater(ctx, x: center.x + 3.5, y: center.y + 3, radius: 0.7)
            }

            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = filled ? "Nocturne active" : "Nocturne inactive"
        return image
    }

    private static func drawCrater(_ ctx: CGContext, x: CGFloat, y: CGFloat, radius: CGFloat) {
        ctx.addEllipse(in: CGRect(x: x - radius, y: y - radius,
                                  width: radius * 2, height: radius * 2))
        ctx.fillPath()
    }
}
