import SwiftUI

/// The ghost from the logo in the poses Hideout shows. The same shapes and numbers as the
/// website's ghost (site/src/ghost), in the logo's coordinates.
enum GhostPose: String, CaseIterable, Sendable {
    /// The logo itself.
    case lean
    /// Sweeps a magnifying glass: watching for a share.
    case detective
    /// A finger up: you're sharing, Hideout keeps quiet.
    case shh
    /// Hat jumps, eyes go wide: something private is in front.
    case alarm
    /// Eyes shut, Z's drift up: Hideout is off.
    case sleep
    /// Waves hello: setup.
    case wave
    /// Looks over a ledge.
    case peek

    /// The pose's frame, in logo units.
    var viewBox: CGRect {
        switch self {
        case .lean, .shh: CGRect(x: -262, y: -162, width: 256, height: 206)
        case .detective: CGRect(x: -262, y: -162, width: 322, height: 206)
        case .alarm: CGRect(x: -262, y: -205, width: 262, height: 249)
        case .sleep: CGRect(x: -262, y: -200, width: 300, height: 244)
        case .wave: CGRect(x: -272, y: -162, width: 266, height: 206)
        case .peek: CGRect(x: -270, y: -166, width: 300, height: 132)
        }
    }
}

/// Shapes shared by the poses, parsed once.
enum GhostShapes {
    /// The logo's body stops at the brim, so a lifted hat would show a flat head. These two
    /// segments along the brim become a round crown that stays inside the hat's outline.
    static let brimSegments =
        "c-14.33,-1.3 -32.39,-4.79 -52.31,-9.37c-34.46,-6.73 -63.68,-13.89 -74.11,-22.59"
    static let crown =
        "C-51,-84 -57,-96 -60,-106C-63,-118 -76,-124 -95,-124C-113,-124 -126,-119 -130,-110"
        + "C-133,-104 -156,-104 -174.68,-102.56"

    // CGPath isn't marked Sendable, but these are built once and never changed.
    nonisolated(unsafe) static let body = parse(LogoPaths.body.replacingOccurrences(of: brimSegments, with: crown))
    nonisolated(unsafe) static let hat = parse(LogoPaths.hat)
    nonisolated(unsafe) static let band = parse(LogoPaths.band)
    /// Left and right eye, as their bounding boxes.
    static let eyes = [parse(LogoPaths.leftEye).boundingBoxOfPath, parse(LogoPaths.rightEye).boundingBoxOfPath]
    /// Between the eyes, a little lower: where a mouth would be.
    static var face: CGPoint {
        CGPoint(x: (eyes[0].midX + eyes[1].midX) / 2, y: eyes[0].midY + 20)
    }

    static func parse(_ d: String) -> CGPath {
        // The paths are constants checked by GhostTests; a typo there is a programming error.
        try! SVGPath.parse(d)
    }

    /// A ghost's arm: a soft flap from a wide root (hidden in the body) to a round tip. `bend`
    /// pushes its middle sideways, positive to the left of travel. Same as site/src/ghost/parts.tsx.
    static func flap(
        root: CGPoint, tip: CGPoint, rootWidth: CGFloat, tipWidth: CGFloat, bend: CGFloat = 0
    ) -> CGPath {
        let length = hypot(tip.x - root.x, tip.y - root.y)
        let ux = (tip.x - root.x) / length
        let uy = (tip.y - root.y) / length
        let nx = uy
        let ny = -ux
        let r0 = rootWidth / 2
        let r1 = tipWidth / 2
        let mx = (root.x + tip.x) / 2 + nx * bend
        let my = (root.y + tip.y) / 2 + ny * bend
        let rm = (r0 + r1) / 2
        func p(_ x: CGFloat, _ y: CGFloat) -> String { String(format: "%.2f,%.2f", x, y) }
        let d =
            "M\(p(root.x + nx * r0, root.y + ny * r0))"
            + " Q\(p(mx + nx * rm, my + ny * rm)) \(p(tip.x + nx * r1, tip.y + ny * r1))"
            + " A\(String(format: "%.2f,%.2f", r1, r1)) 0 0 1 \(p(tip.x - nx * r1, tip.y - ny * r1))"
            + " Q\(p(mx - nx * rm, my - ny * rm)) \(p(root.x - nx * r0, root.y - ny * r0)) Z"
        return parse(d)
    }
}

/// How a pose moves at time `t` (seconds). Pure, so it can be tested and frozen for Reduce Motion.
struct GhostMotion: Equatable {
    var float: CGFloat = 0
    /// Eye height, 1 open, near 0 mid-blink.
    var blink: CGFloat = 1
    /// Degrees, for the arm (and what it holds).
    var arm: CGFloat = 0
    var hatLift: CGFloat = 0
    var shake: CGFloat = 0
    var breath: CGFloat = 1
    /// Per Z: (opacity, rise).
    var zs: [CGPoint] = [CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 0)]

    static let still = GhostMotion()

    static func at(_ t: Double, pose: GhostPose, blinkPeriod: Double = 4.6) -> GhostMotion {
        var m = GhostMotion()
        let wave = { (period: Double) in CGFloat((1 - cos(2 * .pi * t / period)) / 2) }
        // A blink lasts 0.16 s once per period.
        let u = (t.truncatingRemainder(dividingBy: blinkPeriod)) / 0.16
        if u >= 0, u < 1 { m.blink = 1 - 0.92 * CGFloat(sin(.pi * u)) }
        switch pose {
        case .lean, .wave: m.float = -4 * wave(3.2)
        case .detective:
            m.float = -3 * wave(3.6)
            m.arm = -5 + 11 * wave(2.6)
        case .alarm:
            let c = t.truncatingRemainder(dividingBy: 1.6) / 1.6
            m.shake = c < 0.25 ? CGFloat(sin(c / 0.25 * .pi * 5)) * 2.5 : 0
            m.hatLift = c < 0.3 ? -12 * CGFloat(sin(c / 0.3 * .pi)) : 0
        case .sleep:
            m.breath = 1 + 0.03 * wave(3.4)
            m.zs = (0..<3).map { i in
                let c = ((t + Double(3 - i) * 1.2).truncatingRemainder(dividingBy: 3.6)) / 3.6
                let opacity = c < 0.25 ? c / 0.25 : (c > 0.75 ? (1 - c) / 0.25 : 1)
                return CGPoint(x: opacity, y: -20 * c + 8)
            }
        case .shh, .peek: break
        }
        if pose == .wave {
            // A wave: up, a little back, up, back, rest.
            let c = t.truncatingRemainder(dividingBy: 2.4) / 2.4
            let keys: [(Double, CGFloat)] = [(0, 0), (0.12, 16), (0.24, -8), (0.36, 16), (0.48, -8), (0.6, 0), (1, 0)]
            for k in 0..<(keys.count - 1) where c >= keys[k].0 && c <= keys[k + 1].0 {
                let f = CGFloat((c - keys[k].0) / (keys[k + 1].0 - keys[k].0))
                let eased = (1 - cos(.pi * f)) / 2
                m.arm = keys[k].1 + (keys[k + 1].1 - keys[k].1) * eased
            }
        }
        return m
    }
}

/// Draws the ghost in a pose, animated unless Reduce Motion is on (or `animated` is false).
struct GhostView: View {
    let pose: GhostPose
    var animated = true
    /// Shock lines of the alarm pose in the warning red.
    var alarmColor: Color = Brand.alert
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Thinnest line, in points, so a small ghost matches the frames around it.
    static let minimumLine: CGFloat = 1.6
    /// How far past its frame the ghost may draw, as a share of the frame on each side. The
    /// viewBox hugs the shapes, so the outline, the float, a jumping hat or a swinging arm
    /// would otherwise be cut off at the edge.
    static let overflow: CGFloat = 0.2

    var body: some View {
        let box = pose.viewBox
        Color.clear
            .aspectRatio(box.width / box.height, contentMode: .fit)
            .overlay {
                // A canvas clips to its bounds, so it's bigger than the frame and draws the
                // pose in its middle; the extra room lets the edges show.
                GeometryReader { proxy in
                    let grow = 1 + 2 * Self.overflow
                    Group {
                        if animated && !reduceMotion {
                            TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                                canvas(GhostMotion.at(context.date.timeIntervalSinceReferenceDate, pose: pose))
                            }
                        } else {
                            canvas(.still)
                        }
                    }
                    .frame(width: proxy.size.width * grow, height: proxy.size.height * grow)
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                }
            }
            .accessibilityHidden(true)
    }

    private func canvas(_ motion: GhostMotion) -> some View {
        Canvas { context, size in
            let box = pose.viewBox
            let grow = 1 + 2 * Self.overflow
            let frame = CGSize(width: size.width / grow, height: size.height / grow)
            let scale = min(frame.width / box.width, frame.height / box.height)
            context.translateBy(
                x: (size.width - box.width * scale) / 2 - box.minX * scale,
                y: (size.height - box.height * scale) / 2 - box.minY * scale)
            context.scaleBy(x: scale, y: scale)
            // The logo's 4.5 units, but never thinner than the rest of Hideout's lines.
            let line = max(4.5, Self.minimumLine / scale)
            GhostPainter(context: context, motion: motion, alarmColor: alarmColor, line: line).draw(pose)
        }
    }
}

/// Paints a pose into a canvas already set to logo units.
private struct GhostPainter {
    var context: GraphicsContext
    let motion: GhostMotion
    let alarmColor: Color
    /// The line width, in logo units.
    let line: CGFloat
    let paper = GraphicsContext.Shading.color(Brand.paper)
    let ink = GraphicsContext.Shading.color(Brand.ink)

    func draw(_ pose: GhostPose) {
        var c = context
        c.translateBy(x: motion.shake, y: motion.float)
        switch pose {
        case .lean: lean(c)
        case .detective: detective(c)
        case .shh: shh(c)
        case .alarm: alarm(c)
        case .sleep: sleep(c)
        case .wave: wave(c)
        case .peek: peek(c)
        }
    }

    // MARK: Parts

    /// Strokes every shape, then fills every shape on top, so the shapes share one outline and
    /// an arm grows out of the body with no line where they meet.
    private func union(_ c: GraphicsContext, _ shapes: [Path]) {
        for s in shapes { c.stroke(s, with: paper, style: StrokeStyle(lineWidth: line * 2, lineJoin: .round)) }
        for s in shapes { c.fill(s, with: ink) }
    }

    private func shape(_ c: GraphicsContext, _ p: Path, width: CGFloat? = nil) {
        c.fill(p, with: ink)
        c.stroke(p, with: paper, style: StrokeStyle(lineWidth: width ?? line, lineCap: .round, lineJoin: .round))
    }

    private func stroke(_ c: GraphicsContext, _ p: Path, width: CGFloat? = nil, color: Color? = nil) {
        c.stroke(
            p, with: color.map { .color($0) } ?? paper,
            style: StrokeStyle(lineWidth: width ?? line, lineCap: .round, lineJoin: .round))
    }

    private func eyes(_ c: GraphicsContext, grow: CGFloat = 1) {
        for e in GhostShapes.eyes {
            let w = e.width * grow
            let h = e.height * grow * motion.blink
            c.fill(Path(ellipseIn: CGRect(x: e.midX - w / 2, y: e.midY - h / 2, width: w, height: h)), with: paper)
        }
    }

    private func closedEyes(_ c: GraphicsContext) {
        for e in GhostShapes.eyes {
            let w = e.width / 2 + 1.5
            var p = Path()
            p.move(to: CGPoint(x: e.midX - w, y: e.midY - 1))
            p.addQuadCurve(to: CGPoint(x: e.midX + w, y: e.midY - 1), control: CGPoint(x: e.midX, y: e.midY + 7))
            stroke(c, p)
        }
    }

    private func hat(_ c: GraphicsContext) {
        shape(c, Path(GhostShapes.hat))
        stroke(c, Path(GhostShapes.band))
    }

    private func rotated(_ c: GraphicsContext, degrees: CGFloat, around p: CGPoint) -> GraphicsContext {
        var c = c
        c.translateBy(x: p.x, y: p.y)
        c.rotate(by: .degrees(degrees))
        c.translateBy(x: -p.x, y: -p.y)
        return c
    }

    private func flap(
        _ root: CGPoint, _ tip: CGPoint, _ w0: CGFloat, _ w1: CGFloat, _ bend: CGFloat = 0
    ) -> Path {
        Path(GhostShapes.flap(root: root, tip: tip, rootWidth: w0, tipWidth: w1, bend: bend))
    }

    /// The logo ghost; `limbs` join its outline.
    private func ghost(_ c: GraphicsContext, limbs: [Path] = [], limbContext: GraphicsContext? = nil) {
        if limbs.isEmpty {
            union(c, [Path(GhostShapes.body)])
        } else {
            // Limbs may sit in a rotated context; draw strokes then fills across both.
            let lc = limbContext ?? c
            for s in limbs { lc.stroke(s, with: paper, style: StrokeStyle(lineWidth: line * 2, lineJoin: .round)) }
            c.stroke(Path(GhostShapes.body), with: paper, style: StrokeStyle(lineWidth: line * 2, lineJoin: .round))
            for s in limbs { lc.fill(s, with: ink) }
            c.fill(Path(GhostShapes.body), with: ink)
        }
    }

    // MARK: Poses

    private func lean(_ c: GraphicsContext) {
        ghost(c)
        eyes(c)
        hat(c)
    }

    private func detective(_ c: GraphicsContext) {
        let arm = rotated(c, degrees: motion.arm, around: CGPoint(x: -66, y: -40))
        let lens = CGPoint(x: 40, y: -60)
        // The magnifier, held in the arm's round tip.
        var bar = Path()
        bar.move(to: CGPoint(x: -10, y: -44))
        bar.addLine(to: CGPoint(x: 20, y: -54))
        stroke(arm, bar, width: 8 + line * 2)
        arm.stroke(bar, with: ink, style: StrokeStyle(lineWidth: 8, lineCap: .round))
        shape(arm, Path(ellipseIn: CGRect(x: lens.x - 22, y: lens.y - 22, width: 44, height: 44)), width: line * 1.22)
        stroke(arm, Path(ellipseIn: CGRect(x: lens.x - 15, y: lens.y - 15, width: 30, height: 30)))
        var glint = Path()
        glint.addArc(
            center: CGPoint(x: lens.x - 2, y: lens.y - 1), radius: 10, startAngle: .degrees(195),
            endAngle: .degrees(255), clockwise: false)
        stroke(arm, glint, width: line * 0.71)
        ghost(c, limbs: [flap(CGPoint(x: -94, y: -24), CGPoint(x: -8, y: -44), 30, 17, -4)], limbContext: arm)
        eyes(c)
        hat(c)
    }

    private func shh(_ c: GraphicsContext) {
        ghost(c)
        eyes(c)
        let x = GhostShapes.face.x - 1
        union(
            c,
            [
                flap(CGPoint(x: -66, y: -26), CGPoint(x: x - 2, y: -42), 24, 17, -5),
                flap(CGPoint(x: x, y: -40), CGPoint(x: x, y: -59), 9, 8),
            ])
        hat(c)
    }

    private func alarm(_ c: GraphicsContext) {
        ghost(
            c,
            limbs: [
                flap(CGPoint(x: -192, y: -62), CGPoint(x: -228, y: -118), 32, 19, -6),
                flap(CGPoint(x: -68, y: -44), CGPoint(x: 2, y: -96), 32, 16, 6),
            ])
        eyes(c, grow: 1.45)
        var h = c
        h.translateBy(x: 0, y: -34 + motion.hatLift)
        hat(rotated(h, degrees: -9, around: CGPoint(x: -100, y: -110)))
        for (x, y, dx, dy) in [
            (-16.0, -160.0, 14.0, -14.0), (-4, -128, 20, -5), (-28, -186, 4, -18), (-206, -176, -12, -12),
            (-226, -150, -18, -4),
        ] {
            var p = Path()
            p.move(to: CGPoint(x: x, y: y))
            p.addLine(to: CGPoint(x: x + dx, y: y + dy))
            stroke(c, p, color: alarmColor)
        }
    }

    private func sleep(_ c: GraphicsContext) {
        shape(c, Path(GhostShapes.parse("M-228,-186 a26,26 0 1,0 30,36 a20,20 0 1,1 -30,-36 z")))
        var b = c
        b.translateBy(x: -150, y: 20)
        b.scaleBy(x: 1, y: motion.breath)
        b.translateBy(x: 150, y: -20)
        ghost(b)
        closedEyes(b)
        var h = b
        h.translateBy(x: -1, y: 4)
        hat(rotated(h, degrees: 3, around: CGPoint(x: -100, y: -100)))
        for (i, z) in [(-24.0, -104.0, 12.0), (-4, -136, 16), (18, -176, 20)].enumerated() {
            let m = motion.zs[i]
            var zc = c
            zc.opacity = m.x
            zc.translateBy(x: 0, y: m.y)
            var p = Path()
            p.move(to: CGPoint(x: z.0, y: z.1))
            p.addLine(to: CGPoint(x: z.0 + z.2, y: z.1))
            p.addLine(to: CGPoint(x: z.0, y: z.1 + z.2 * 1.1))
            p.addLine(to: CGPoint(x: z.0 + z.2, y: z.1 + z.2 * 1.1))
            stroke(zc, p)
        }
    }

    private func wave(_ c: GraphicsContext) {
        let arm = rotated(c, degrees: motion.arm, around: CGPoint(x: -194, y: -62))
        ghost(c, limbs: [flap(CGPoint(x: -190, y: -60), CGPoint(x: -236, y: -120), 32, 20, -8)], limbContext: arm)
        stroke(arm, Path(GhostShapes.parse("M-252,-118 a18,18 0 0 1 2,-22")), width: line * 0.71)
        stroke(arm, Path(GhostShapes.parse("M-262,-110 a28,28 0 0 1 4,-38")), width: line * 0.71)
        eyes(c)
        hat(c)
    }

    private func peek(_ c: GraphicsContext) {
        let edge: CGFloat = -34
        var clipped = c
        clipped.clip(to: Path(CGRect(x: -300, y: -240, width: 400, height: 240 + edge)))
        let r = rotated(clipped, degrees: -9, around: CGPoint(x: -110, y: -80))
        ghost(r)
        eyes(r)
        hat(r)
        var ledge = Path()
        ledge.move(to: CGPoint(x: -268, y: edge))
        ledge.addLine(to: CGPoint(x: 28, y: edge))
        stroke(c, ledge)
        for x in [-158.0, -64.0] {
            var hand = Path()
            hand.move(to: CGPoint(x: x - 13, y: edge))
            hand.addCurve(
                to: CGPoint(x: x + 13, y: edge), control1: CGPoint(x: x - 13, y: edge - 13),
                control2: CGPoint(x: x + 13, y: edge - 13))
            shape(c, hand)
            for dx in [-4.0, 4.0] {
                var f = Path()
                f.move(to: CGPoint(x: x + dx, y: edge - 9))
                f.addLine(to: CGPoint(x: x + dx, y: edge - 1))
                stroke(c, f, width: line * 0.71)
            }
        }
    }
}
