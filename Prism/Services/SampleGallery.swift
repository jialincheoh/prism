import UIKit

/// Generates a labeled set of synthetic "scenes" with Core Graphics so the app has rich,
/// visually-distinct content in the Simulator with no photo library and no bundled assets.
/// Each category has a distinct palette + shapes, so Vision feature-prints cluster them and
/// search-by-example returns same-category siblings — a self-contained, reproducible demo.
enum SampleGallery {

    static let categories = ["sunset", "ocean", "forest", "city", "flowers", "mountains"]

    static func generate(perCategory: Int = 5, size: CGFloat = 320) -> [PhotoItem] {
        var items: [PhotoItem] = []
        for label in categories {
            for v in 0..<perCategory {
                let image = render(size: size) { ctx, rect in draw(label, ctx, rect, variant: v) }
                items.append(PhotoItem(id: "\(label)-\(v)", image: image, label: label))
            }
        }
        return items
    }

    // MARK: - Drawing

    private static func render(size: CGFloat, _ body: (CGContext, CGRect) -> Void) -> UIImage {
        let rect = CGRect(x: 0, y: 0, width: size, height: size)
        return UIGraphicsImageRenderer(size: rect.size).image { c in body(c.cgContext, rect) }
    }

    private static func draw(_ label: String, _ ctx: CGContext, _ r: CGRect, variant v: Int) {
        let j = CGFloat(v) * 0.05 // small per-variant jitter
        switch label {
        case "sunset":
            gradient(ctx, r, [c(1.0, 0.55 + j, 0.2), c(0.95, 0.3, 0.45), c(0.4, 0.15, 0.4)])
            disc(ctx, center: CGPoint(x: r.midX, y: r.maxY * (0.55 + j)), radius: r.width * 0.16, color: c(1, 0.92, 0.6))
        case "ocean":
            gradient(ctx, r, [c(0.5, 0.8, 0.95), c(0.1, 0.45, 0.8), c(0.02, 0.2, 0.5)])
            waves(ctx, r, color: c(0.85, 0.95, 1.0, 0.5), offset: j)
        case "forest":
            gradient(ctx, r, [c(0.6, 0.85, 0.5), c(0.15, 0.5, 0.2), c(0.05, 0.25, 0.1)])
            trees(ctx, r, color: c(0.1, 0.35, 0.12), seed: v)
        case "city":
            gradient(ctx, r, [c(0.75, 0.78, 0.82), c(0.45, 0.48, 0.55)])
            buildings(ctx, r, color: c(0.25, 0.27, 0.32), seed: v)
        case "flowers":
            gradient(ctx, r, [c(0.55, 0.8, 0.45), c(0.3, 0.6, 0.25)])
            dots(ctx, r, palette: [c(0.95, 0.3, 0.5), c(1.0, 0.8, 0.2), c(0.8, 0.4, 0.9)], seed: v)
        case "mountains":
            gradient(ctx, r, [c(0.6, 0.8, 0.95), c(0.8, 0.85, 0.92)])
            peaks(ctx, r, rock: c(0.4, 0.42, 0.5), snow: c(0.97, 0.98, 1.0), seed: v)
        default:
            gradient(ctx, r, [c(0.5, 0.5, 0.5), c(0.2, 0.2, 0.2)])
        }
    }

    // MARK: - Primitives

    private static func c(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> UIColor {
        UIColor(red: min(1, r), green: min(1, g), blue: min(1, b), alpha: a)
    }

    private static func gradient(_ ctx: CGContext, _ r: CGRect, _ colors: [UIColor]) {
        let cgColors = colors.map { $0.cgColor } as CFArray
        let space = CGColorSpaceCreateDeviceRGB()
        let stops = (0..<colors.count).map { CGFloat($0) / CGFloat(max(1, colors.count - 1)) }
        guard let grad = CGGradient(colorsSpace: space, colors: cgColors, locations: stops) else { return }
        ctx.drawLinearGradient(grad, start: CGPoint(x: r.midX, y: r.minY),
                               end: CGPoint(x: r.midX, y: r.maxY), options: [])
    }

    private static func disc(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: UIColor) {
        ctx.setFillColor(color.cgColor)
        ctx.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    private static func waves(_ ctx: CGContext, _ r: CGRect, color: UIColor, offset: CGFloat) {
        ctx.setStrokeColor(color.cgColor); ctx.setLineWidth(r.width * 0.012)
        for i in stride(from: r.height * 0.5, to: r.height, by: r.height * 0.09) {
            let path = UIBezierPath(); path.move(to: CGPoint(x: 0, y: i))
            var x: CGFloat = 0
            while x < r.width {
                path.addQuadCurve(to: CGPoint(x: x + r.width * 0.12, y: i),
                                  controlPoint: CGPoint(x: x + r.width * 0.06, y: i - r.height * (0.02 + offset)))
                x += r.width * 0.12
            }
            ctx.addPath(path.cgPath); ctx.strokePath()
        }
    }

    private static func trees(_ ctx: CGContext, _ r: CGRect, color: UIColor, seed: Int) {
        var rng = SplitMix64(seed: UInt64(seed + 1))
        ctx.setFillColor(color.cgColor)
        for _ in 0..<14 {
            let x = CGFloat(rng.next() % 1000) / 1000 * r.width
            let h = r.height * (0.18 + CGFloat(rng.next() % 200) / 1000)
            let base = r.maxY - CGFloat(rng.next() % 200) / 1000 * r.height * 0.3
            let w = h * 0.5
            ctx.move(to: CGPoint(x: x, y: base - h))
            ctx.addLine(to: CGPoint(x: x - w / 2, y: base))
            ctx.addLine(to: CGPoint(x: x + w / 2, y: base))
            ctx.closePath(); ctx.fillPath()
        }
    }

    private static func buildings(_ ctx: CGContext, _ r: CGRect, color: UIColor, seed: Int) {
        var rng = SplitMix64(seed: UInt64(seed + 7))
        ctx.setFillColor(color.cgColor)
        var x: CGFloat = 0
        while x < r.width {
            let w = r.width * (0.08 + CGFloat(rng.next() % 80) / 1000)
            let h = r.height * (0.3 + CGFloat(rng.next() % 500) / 1000)
            ctx.fill(CGRect(x: x, y: r.maxY - h, width: w * 0.9, height: h))
            x += w
        }
    }

    private static func dots(_ ctx: CGContext, _ r: CGRect, palette: [UIColor], seed: Int) {
        var rng = SplitMix64(seed: UInt64(seed + 11))
        for _ in 0..<26 {
            let x = CGFloat(rng.next() % 1000) / 1000 * r.width
            let y = CGFloat(rng.next() % 1000) / 1000 * r.height
            let rad = r.width * (0.02 + CGFloat(rng.next() % 40) / 1000)
            disc(ctx, center: CGPoint(x: x, y: y), radius: rad, color: palette[Int(rng.next() % UInt64(palette.count))])
        }
    }

    private static func peaks(_ ctx: CGContext, _ r: CGRect, rock: UIColor, snow: UIColor, seed: Int) {
        var rng = SplitMix64(seed: UInt64(seed + 3))
        for k in 0..<3 {
            let cx = r.width * (0.25 + CGFloat(k) * 0.28)
            let h = r.height * (0.45 + CGFloat(rng.next() % 250) / 1000)
            let w = r.width * 0.4
            ctx.setFillColor(rock.cgColor)
            ctx.move(to: CGPoint(x: cx, y: r.maxY - h))
            ctx.addLine(to: CGPoint(x: cx - w / 2, y: r.maxY))
            ctx.addLine(to: CGPoint(x: cx + w / 2, y: r.maxY))
            ctx.closePath(); ctx.fillPath()
            // snow cap
            ctx.setFillColor(snow.cgColor)
            let capH = h * 0.25
            ctx.move(to: CGPoint(x: cx, y: r.maxY - h))
            ctx.addLine(to: CGPoint(x: cx - w * 0.12, y: r.maxY - h + capH))
            ctx.addLine(to: CGPoint(x: cx + w * 0.12, y: r.maxY - h + capH))
            ctx.closePath(); ctx.fillPath()
        }
    }
}
