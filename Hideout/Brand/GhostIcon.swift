import AppKit

/// The menu bar icon: the logo ghost's silhouette (body and fedora), drawn for the menu bar.
/// Template images, so macOS colors them like every other menu bar icon, except the warning,
/// which is the one red thing in Hideout.
@MainActor
enum GhostIcon {
    enum Look: CaseIterable {
        /// Hideout is off: outline, eyes shut.
        case off
        /// Watching for a share: outline, eyes open.
        case watching
        /// You're sharing: filled, eyes cut out.
        case sharing
        /// Something private is in front: filled red.
        case alert
    }

    static let size = NSSize(width: 22, height: 16)

    private static var cache: [Look: NSImage] = [:]

    static func image(_ look: Look) -> NSImage {
        if let image = cache[look] { return image }
        let image = NSImage(size: size, flipped: true) { rect in
            guard let cg = NSGraphicsContext.current?.cgContext else { return false }
            draw(look, in: rect, context: cg)
            return true
        }
        image.isTemplate = look != .alert
        cache[look] = image
        return image
    }

    private static func draw(_ look: Look, in rect: CGRect, context cg: CGContext) {
        let silhouette = CGMutablePath()
        silhouette.addPath(GhostShapes.body)
        silhouette.addPath(GhostShapes.hat)
        let box = silhouette.boundingBoxOfPath
        let scale = min(rect.width / box.width, (rect.height - 1) / box.height)
        cg.translateBy(
            x: rect.midX - box.midX * scale,
            y: rect.midY - box.midY * scale)
        cg.scaleBy(x: scale, y: scale)

        let line = 1.3 / scale
        let ink = look == .alert ? Brand.nsAlert.cgColor : NSColor.black.cgColor
        cg.setFillColor(ink)
        cg.setStrokeColor(ink)
        cg.setLineJoin(.round)
        cg.setLineCap(.round)

        // Eyes, drawn larger than in the logo so they read at menu bar size.
        let eyes: [CGRect] = GhostShapes.eyes.map { e in
            let w: CGFloat = e.width * 1.7
            let h: CGFloat = e.height * 1.6
            return CGRect(x: e.midX - w / 2, y: e.midY - h / 2, width: w, height: h)
        }

        switch look {
        case .sharing, .alert:
            for p in [GhostShapes.body, GhostShapes.hat] {
                cg.addPath(p)
                cg.fillPath()
            }
            cg.setBlendMode(look == .alert ? .normal : .clear)
            if look == .alert { cg.setFillColor(NSColor.white.cgColor) }
            for e in eyes { cg.fillEllipse(in: e) }
            // The hat's band, so the fedora still reads as a hat.
            cg.setLineWidth(line * 0.9)
            cg.addPath(GhostShapes.band)
            if look == .alert { cg.setStrokeColor(NSColor.white.cgColor) }
            cg.strokePath()
        case .watching, .off:
            // One outline around body and hat together: wide strokes, then the insides cleared.
            cg.setLineWidth(line * 2)
            for p in [GhostShapes.body, GhostShapes.hat] {
                cg.addPath(p)
                cg.strokePath()
            }
            cg.setBlendMode(.clear)
            for p in [GhostShapes.body, GhostShapes.hat] {
                cg.addPath(p)
                cg.fillPath()
            }
            cg.setBlendMode(.normal)
            // The brim and band inside the outline.
            cg.setLineWidth(line)
            cg.addPath(GhostShapes.hat)
            cg.strokePath()
            if look == .watching {
                for e in eyes { cg.fillEllipse(in: e) }
            } else {
                cg.setLineWidth(line * 0.9)
                for e in eyes {
                    cg.move(to: CGPoint(x: e.minX, y: e.midY))
                    cg.addQuadCurve(to: CGPoint(x: e.maxX, y: e.midY), control: CGPoint(x: e.midX, y: e.maxY))
                }
                cg.strokePath()
            }
        }
    }
}
