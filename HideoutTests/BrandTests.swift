import AppKit
import CoreGraphics
import Foundation
import Testing

@testable import Hideout

/// The logo's SVG, read from the repo next to this file.
private let logoSVG: String = {
    let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/media/logo-white.svg")
    return (try? String(contentsOf: url, encoding: .utf8)) ?? ""
}()

struct SVGPathTests {
    private func box(_ d: String) throws -> CGRect { try SVGPath.parse(d).boundingBoxOfPath }

    @Test func absoluteAndRelativeLines() throws {
        #expect(try box("M10,10 L30,10 L30,40 Z") == CGRect(x: 10, y: 10, width: 20, height: 30))
        #expect(try box("M10,10 l20,0 l0,30 z") == CGRect(x: 10, y: 10, width: 20, height: 30))
        #expect(try box("M0,0 h50 v-20 H10") == CGRect(x: 0, y: -20, width: 50, height: 20))
    }

    @Test func repeatedRelativeSegmentsMoveFromEachOther() throws {
        // Two lines in one "l": the second starts where the first ended.
        let p = try SVGPath.parse("M0,0 l10,0 10,0")
        #expect(p.currentPoint == CGPoint(x: 20, y: 0))
        // Implicit lines after a move.
        #expect(try SVGPath.parse("m5,5 10,0 0,10").currentPoint == CGPoint(x: 15, y: 15))
    }

    @Test func numbersWithoutSeparators() throws {
        // "-2.39,-0.37l..." and ".5.5" style numbers, as in the logo.
        #expect(try SVGPath.parse("M0,0l-2.39,-0.37").currentPoint.x == -2.39)
        #expect(try SVGPath.parse("M0,0 l.5.5").currentPoint == CGPoint(x: 0.5, y: 0.5))
    }

    @Test func arcsEndWhereTheySay() throws {
        let half = try SVGPath.parse("M0,0 A10,10 0 0 1 20,0")
        #expect(abs(half.currentPoint.x - 20) < 0.001)
        #expect(abs(half.currentPoint.y) < 0.001)
        // A half circle bulges 10 out on one side.
        #expect(abs(half.boundingBoxOfPath.height - 10) < 0.1)
        // Flags written together ("0 01") still parse.
        #expect(try SVGPath.parse("M0,0 a5,5 0 0120,0").currentPoint.x > 19.99)
    }

    @Test func quadraticAndSmoothCurves() throws {
        #expect(try SVGPath.parse("M0,0 Q10,10 20,0 T40,0").currentPoint == CGPoint(x: 40, y: 0))
        #expect(try SVGPath.parse("M0,0 C0,10 10,10 10,0 S20,-10 20,0").currentPoint == CGPoint(x: 20, y: 0))
    }

    @Test func garbageIsRefused() {
        #expect(throws: SVGPath.ParseError.self) { try SVGPath.parse("M0,0 L10") }
        #expect(throws: SVGPath.ParseError.self) { try SVGPath.parse("M0,0 X5,5") }
    }
}

struct LogoTests {
    @Test func pathsMatchTheLogoFile() throws {
        try #require(!logoSVG.isEmpty, "docs/media/logo-white.svg should be readable")
        let paths = logoSVG.matches(of: /<path d="([^"]+)"/).map { String($0.output.1) }
        #expect(
            paths == [
                LogoPaths.wordmark, LogoPaths.body, LogoPaths.hat, LogoPaths.band, LogoPaths.leftEye,
                LogoPaths.rightEye,
            ])
        let viewBox = try #require(logoSVG.firstMatch(of: /viewBox="([^"]+)"/)).output.1
        let numbers = viewBox.split(separator: " ").compactMap { Double($0) }
        let box = LogoPaths.viewBox
        let expected = [box.minX, box.minY, box.width, box.height].map(Double.init)
        #expect(numbers.count == 4)
        #expect(zip(numbers, expected).allSatisfy { abs($0 - $1) < 0.0001 })
    }

    @Test func everyLogoPathParses() throws {
        for d in [
            LogoPaths.wordmark, LogoPaths.body, LogoPaths.hat, LogoPaths.band, LogoPaths.leftEye, LogoPaths.rightEye,
        ] {
            let box = try SVGPath.parse(d).boundingBoxOfPath
            #expect(LogoPaths.viewBox.insetBy(dx: -1, dy: -1).contains(box))
        }
    }

    @Test func theRoundCrownReplacesTheFlatTop() throws {
        #expect(LogoPaths.body.contains(GhostShapes.brimSegments))
        let flat = try SVGPath.parse(LogoPaths.body).boundingBoxOfPath
        let round = GhostShapes.body.boundingBoxOfPath
        // The crown rises above the brim line, but stays inside the hat.
        #expect(round.minY < flat.minY)
        #expect(round.minY > GhostShapes.hat.boundingBoxOfPath.minY)
    }

    @Test func eyesAreWhereTheLogoHasThem() {
        let eyes = GhostShapes.eyes
        #expect(abs(eyes[0].midX - -103.04) < 0.05)
        #expect(abs(eyes[1].midX - -72.95) < 0.05)
        #expect(abs(eyes[0].midY - -64.78) < 0.05)
        #expect(abs(eyes[0].width - 12.62) < 0.05)
    }
}

struct GhostTests {
    @Test func poseFollowsHideoutsState() {
        #expect(GhostPose.showing(.off, alerting: false) == .sleep)
        #expect(GhostPose.showing(.watching, alerting: false) == .detective)
        #expect(GhostPose.showing(.sharing, alerting: false) == .shh)
        #expect(GhostPose.showing(.manual, alerting: false) == .shh)
        #expect(GhostPose.showing(.holding, alerting: false) == .peek)
        #expect(GhostPose.showing(.sharing, alerting: true) == .alarm)
        // A stale warning never alarms when nothing is being shared.
        #expect(GhostPose.showing(.watching, alerting: true) == .detective)
        #expect(GhostPose.showing(.off, alerting: true) == .sleep)
    }

    @Test func eyesBlinkBrieflyOncePerPeriod() {
        #expect(GhostMotion.at(0.08, pose: .lean, blinkPeriod: 4).blink < 0.2)
        #expect(GhostMotion.at(0.5, pose: .lean, blinkPeriod: 4).blink == 1)
        #expect(GhostMotion.at(4.08, pose: .lean, blinkPeriod: 4).blink < 0.2)
        var closed = 0.0
        for step in 0..<400 where GhostMotion.at(Double(step) / 100, pose: .lean, blinkPeriod: 4).blink < 0.5 {
            closed += 0.01
        }
        // Shut for about a tenth of a second in four.
        #expect(closed > 0.05 && closed < 0.15)
    }

    @Test func motionStaysInRange() {
        for step in 0..<600 {
            let t = Double(step) / 60
            let detective = GhostMotion.at(t, pose: .detective)
            #expect(detective.arm >= -5.01 && detective.arm <= 6.01)
            let wave = GhostMotion.at(t, pose: .wave)
            #expect(wave.arm >= -8.01 && wave.arm <= 16.01)
            let sleep = GhostMotion.at(t, pose: .sleep)
            #expect(sleep.zs.allSatisfy { $0.x >= 0 && $0.x <= 1 })
            #expect(sleep.breath >= 1 && sleep.breath <= 1.031)
            #expect(abs(GhostMotion.at(t, pose: .alarm).shake) <= 2.5)
        }
    }

    @Test func stillIsNeutral() {
        let still = GhostMotion.still
        #expect(still.blink == 1 && still.arm == 0 && still.float == 0 && still.hatLift == 0)
    }

    @Test func flapEndsInARoundTip() {
        let flap = GhostShapes.flap(
            root: CGPoint(x: 0, y: 0), tip: CGPoint(x: 100, y: 0), rootWidth: 30, tipWidth: 16)
        let box = flap.boundingBoxOfPath
        // From the root to past the tip by the tip's radius.
        #expect(abs(box.maxX - 108) < 0.5)
        #expect(abs(box.minX - 0) < 0.5)
        #expect(abs(box.height - 30) < 1)
    }

    @Test func everyPoseHasAFrame() {
        for pose in GhostPose.allCases {
            #expect(pose.viewBox.width > 0 && pose.viewBox.height > 0)
        }
    }
}

@MainActor
struct BrandTests {
    @Test func shortcutsSplitIntoKeys() {
        #expect(KeyCaps.keys(in: "⌃⌥⌘G") == ["⌃", "⌥", "⌘", "G"])
        #expect(KeyCaps.keys(in: "⌘Space") == ["⌘", "Space"])
        #expect(KeyCaps.keys(in: "⇧⌘F12") == ["⇧", "⌘", "F12"])
        #expect(KeyCaps.keys(in: "") == [])
    }

    @Test func bungeeRegisters() {
        #expect(Brand.registerFonts())
        #expect(NSFont(name: Brand.displayFontName, size: 12) != nil)
    }

    @Test func menuBarIconsAreTemplatesExceptTheWarning() {
        for look in GhostIcon.Look.allCases {
            let image = GhostIcon.image(look)
            #expect(image.size == GhostIcon.size)
            #expect(image.isTemplate == (look != .alert))
            #expect(image.cgImage(forProposedRect: nil, context: nil, hints: nil) != nil)
        }
    }

    @Test func menuBarIconsLookDifferent() throws {
        func pixels(_ look: GhostIcon.Look) throws -> Data {
            let image = GhostIcon.image(look)
            let tiff = try #require(image.tiffRepresentation)
            let rep = try #require(NSBitmapImageRep(data: tiff))
            return try #require(rep.representation(using: .png, properties: [:]))
        }
        let looks = try GhostIcon.Look.allCases.map(pixels)
        #expect(Set(looks).count == looks.count)
    }
}
