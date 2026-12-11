import CoreGraphics
import Foundation

/// Turns SVG path data (the `d` attribute) into a `CGPath`, so Hideout can draw its logo and ghost
/// from the same paths as `docs/media/logo-white.svg`. Covers M L H V C S Q T A Z, absolute and
/// relative, which is everything the logo and the ghost's poses use.
enum SVGPath {
    enum ParseError: Error, Equatable {
        case unexpected(Character, at: Int)
        case missingNumber(command: Character)
    }

    static func parse(_ d: String) throws -> CGPath {
        var scanner = Scanner(Array(d.unicodeScalars))
        let path = CGMutablePath()
        var current = CGPoint.zero
        var start = CGPoint.zero
        /// The previous command's second control point, for S and T reflections.
        var lastControl: CGPoint?
        var lastCommand: Character = " "

        while let command = scanner.nextCommand() {
            let relative = command.isLowercase
            let upper = Character(command.uppercased())

            var first = true
            repeat {
                // Relative coordinates count from the current point, which moves with every
                // segment, also within one command ("c ... ... ..." with several curves).
                let origin = relative ? current : .zero
                func point(_ x: Double, _ y: Double) -> CGPoint {
                    CGPoint(x: origin.x + x, y: origin.y + y)
                }
                switch upper {
                case "M":
                    let p = try point(scanner.number(for: command), scanner.number(for: command))
                    if first {
                        path.move(to: p)
                        start = p
                    } else {
                        path.addLine(to: p)
                    }
                    current = p
                    lastControl = nil
                case "L":
                    let p = try point(scanner.number(for: command), scanner.number(for: command))
                    path.addLine(to: p)
                    current = p
                    lastControl = nil
                case "H":
                    let x = try scanner.number(for: command)
                    current = CGPoint(x: relative ? current.x + x : x, y: current.y)
                    path.addLine(to: current)
                    lastControl = nil
                case "V":
                    let y = try scanner.number(for: command)
                    current = CGPoint(x: current.x, y: relative ? current.y + y : y)
                    path.addLine(to: current)
                    lastControl = nil
                case "C":
                    let c1 = try point(scanner.number(for: command), scanner.number(for: command))
                    let c2 = try point(scanner.number(for: command), scanner.number(for: command))
                    let p = try point(scanner.number(for: command), scanner.number(for: command))
                    path.addCurve(to: p, control1: c1, control2: c2)
                    current = p
                    lastControl = c2
                case "S":
                    let c1 =
                        "CcSs".contains(lastCommand) ? reflect(lastControl ?? current, around: current) : current
                    let c2 = try point(scanner.number(for: command), scanner.number(for: command))
                    let p = try point(scanner.number(for: command), scanner.number(for: command))
                    path.addCurve(to: p, control1: c1, control2: c2)
                    current = p
                    lastControl = c2
                case "Q":
                    let c = try point(scanner.number(for: command), scanner.number(for: command))
                    let p = try point(scanner.number(for: command), scanner.number(for: command))
                    path.addQuadCurve(to: p, control: c)
                    current = p
                    lastControl = c
                case "T":
                    let c =
                        "QqTt".contains(lastCommand) ? reflect(lastControl ?? current, around: current) : current
                    let p = try point(scanner.number(for: command), scanner.number(for: command))
                    path.addQuadCurve(to: p, control: c)
                    current = p
                    lastControl = c
                case "A":
                    let rx = try scanner.number(for: command)
                    let ry = try scanner.number(for: command)
                    let rotation = try scanner.number(for: command)
                    let large = try scanner.flag(for: command)
                    let sweep = try scanner.flag(for: command)
                    let p = try point(scanner.number(for: command), scanner.number(for: command))
                    addArc(
                        to: path, from: current, to: p, rx: rx, ry: ry, rotation: rotation, large: large,
                        sweep: sweep)
                    current = p
                    lastControl = nil
                case "Z":
                    path.closeSubpath()
                    current = start
                    lastControl = nil
                default:
                    throw ParseError.unexpected(command, at: scanner.index)
                }
                lastCommand = command
                first = false
            } while upper != "Z" && scanner.hasNumber
        }
        return path
    }

    private static func reflect(_ p: CGPoint, around c: CGPoint) -> CGPoint {
        CGPoint(x: 2 * c.x - p.x, y: 2 * c.y - p.y)
    }

    /// SVG's endpoint arc, converted to its center form and drawn as cubic curves
    /// (SVG 1.1, appendix F.6).
    private static func addArc(
        to path: CGMutablePath, from p0: CGPoint, to p1: CGPoint, rx rxIn: Double, ry ryIn: Double,
        rotation: Double, large: Bool, sweep: Bool
    ) {
        var rx = abs(rxIn)
        var ry = abs(ryIn)
        if rx == 0 || ry == 0 || p0 == p1 {
            path.addLine(to: p1)
            return
        }
        let phi = rotation * .pi / 180
        let cosPhi = cos(phi)
        let sinPhi = sin(phi)
        let dx = (p0.x - p1.x) / 2
        let dy = (p0.y - p1.y) / 2
        let x1 = cosPhi * dx + sinPhi * dy
        let y1 = -sinPhi * dx + cosPhi * dy
        let lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lambda > 1 {
            rx *= lambda.squareRoot()
            ry *= lambda.squareRoot()
        }
        let numerator = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        let denominator = rx * rx * y1 * y1 + ry * ry * x1 * x1
        var coefficient = (max(0, numerator) / denominator).squareRoot()
        if large == sweep { coefficient = -coefficient }
        let cxp = coefficient * rx * y1 / ry
        let cyp = -coefficient * ry * x1 / rx
        let cx = cosPhi * cxp - sinPhi * cyp + (p0.x + p1.x) / 2
        let cy = sinPhi * cxp + cosPhi * cyp + (p0.y + p1.y) / 2

        func angle(_ ux: Double, _ uy: Double, _ vx: Double, _ vy: Double) -> Double {
            let sign: Double = ux * vy - uy * vx < 0 ? -1 : 1
            let dot = ux * vx + uy * vy
            let length = (ux * ux + uy * uy).squareRoot() * (vx * vx + vy * vy).squareRoot()
            return sign * acos(min(1, max(-1, dot / length)))
        }
        let theta1 = angle(1, 0, (x1 - cxp) / rx, (y1 - cyp) / ry)
        var delta = angle((x1 - cxp) / rx, (y1 - cyp) / ry, (-x1 - cxp) / rx, (-y1 - cyp) / ry)
        if !sweep && delta > 0 { delta -= 2 * .pi }
        if sweep && delta < 0 { delta += 2 * .pi }

        // One cubic per quarter turn at most.
        let segments = max(1, Int((abs(delta) / (.pi / 2)).rounded(.up)))
        let step = delta / Double(segments)
        let k = 4.0 / 3.0 * tan(step / 4)
        var t = theta1
        for _ in 0..<segments {
            let cos1 = cos(t)
            let sin1 = sin(t)
            let cos2 = cos(t + step)
            let sin2 = sin(t + step)
            func map(_ x: Double, _ y: Double) -> CGPoint {
                CGPoint(x: cx + rx * x * cosPhi - ry * y * sinPhi, y: cy + rx * x * sinPhi + ry * y * cosPhi)
            }
            path.addCurve(
                to: map(cos2, sin2),
                control1: map(cos1 - k * sin1, sin1 + k * cos1),
                control2: map(cos2 + k * sin2, sin2 - k * cos2))
            t += step
        }
    }

    private struct Scanner {
        let scalars: [Unicode.Scalar]
        var index = 0

        init(_ scalars: [Unicode.Scalar]) { self.scalars = scalars }

        mutating func skipSeparators() {
            while index < scalars.count,
                scalars[index] == " " || scalars[index] == ","
                    || scalars[index] == "\n" || scalars[index] == "\t" || scalars[index] == "\r"
            {
                index += 1
            }
        }

        var hasNumber: Bool {
            mutating get {
                skipSeparators()
                guard index < scalars.count else { return false }
                let c = scalars[index]
                return c == "-" || c == "+" || c == "." || ("0"..."9").contains(c)
            }
        }

        mutating func nextCommand() -> Character? {
            skipSeparators()
            guard index < scalars.count else { return nil }
            let c = Character(scalars[index])
            guard c.isLetter else { return c }
            index += 1
            return c
        }

        mutating func number(for command: Character) throws -> Double {
            skipSeparators()
            let begin = index
            if index < scalars.count, scalars[index] == "-" || scalars[index] == "+" { index += 1 }
            var seenDot = false
            var seenExponent = false
            while index < scalars.count {
                let c = scalars[index]
                if ("0"..."9").contains(c) {
                    index += 1
                } else if c == ".", !seenDot, !seenExponent {
                    seenDot = true
                    index += 1
                } else if c == "e" || c == "E", !seenExponent {
                    seenExponent = true
                    index += 1
                    if index < scalars.count, scalars[index] == "-" || scalars[index] == "+" { index += 1 }
                } else {
                    break
                }
            }
            let text = String(String.UnicodeScalarView(scalars[begin..<index]))
            guard let value = Double(text) else { throw ParseError.missingNumber(command: command) }
            return value
        }

        /// Arc flags may be written without separators ("0 01 ...").
        mutating func flag(for command: Character) throws -> Bool {
            skipSeparators()
            guard index < scalars.count, scalars[index] == "0" || scalars[index] == "1" else {
                throw ParseError.missingNumber(command: command)
            }
            defer { index += 1 }
            return scalars[index] == "1"
        }
    }
}
