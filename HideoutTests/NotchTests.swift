import CoreGraphics
import Foundation
import Testing

@testable import Hideout

struct NotchGeometryTests {
    /// The MacBook this was built on: 1512 x 982 points, a notch about 185 wide and 32 tall.
    private let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
    private let left = CGRect(x: 0, y: 950, width: 663.5, height: 32)
    private let right = CGRect(x: 848.5, y: 950, width: 663.5, height: 32)

    @Test func findsTheNotchBetweenTheTopAreas() {
        let g = NotchGeometry.make(screenFrame: screen, safeTop: 32, leftArea: left, rightArea: right)
        #expect(g.hasNotch)
        #expect(g.notch == CGRect(x: 663.5, y: 950, width: 185, height: 32))
    }

    @Test func collapsedHugsTheNotch() {
        let g = NotchGeometry.make(screenFrame: screen, safeTop: 32, leftArea: left, rightArea: right)
        let frame = g.collapsedFrame
        #expect(frame.midX == g.notch.midX)
        #expect(frame.maxY == screen.maxY)
        #expect(frame.height == 32)
        #expect(frame.width == 185 + 2 * NotchGeometry.earWidth)
    }

    @Test func expandedDropsFromTheTopCentered() {
        let g = NotchGeometry.make(screenFrame: screen, safeTop: 32, leftArea: left, rightArea: right)
        let frame = g.expandedFrame(height: 260)
        #expect(frame.maxY == screen.maxY)
        #expect(frame.midX == g.notch.midX)
        #expect(frame.height == 260)
        #expect(frame.width >= NotchGeometry.expandedSize.width)
    }

    @Test func noNotchMeansAPillUnderTheMenuBar() {
        let g = NotchGeometry.make(screenFrame: screen, safeTop: 0, leftArea: nil, rightArea: nil)
        #expect(!g.hasNotch)
        let pill = g.collapsedFrame
        #expect(pill.size == NotchGeometry.pillSize)
        #expect(pill.midX == screen.midX)
        #expect(pill.maxY < screen.maxY - 20)
        #expect(g.expandedFrame(height: 200).maxY <= pill.maxY)
    }

    @Test func externalDisplayGeometryHasItsOwnOrigin() {
        let external = CGRect(x: 1512, y: 0, width: 1920, height: 1080)
        let g = NotchGeometry.make(screenFrame: external, safeTop: 0, leftArea: nil, rightArea: nil)
        #expect(g.collapsedFrame.midX == external.midX)
    }
}

@MainActor
struct SurfaceSettingsTests {
    private func state() -> AppState {
        let name = "ghost-tests-\(UUID().uuidString)"
        let journal = JournalBox(
            store: JournalStore(
                url: FileManager.default.temporaryDirectory.appendingPathComponent("\(name)/journal.json")))
        return AppState(defaults: UserDefaults(suiteName: name)!, journal: journal, signatures: [])
    }

    @Test func menuBarByDefault() {
        let s = state()
        #expect(s.menuBarInserted)
        #expect(!s.showInNotch)
    }

    @Test func nowhereHidesTheMenuBarButRemembersIt() {
        let s = state()
        s.hideEverywhere = true
        #expect(!s.menuBarInserted)
        s.hideEverywhere = false
        #expect(s.menuBarInserted)
    }

    @Test func swiftUIWritingBackFalseDuringNowhereKeepsTheSetting() {
        let s = state()
        s.hideEverywhere = true
        s.menuBarInserted = false
        s.hideEverywhere = false
        #expect(s.showInMenuBar)
        #expect(s.menuBarInserted)
    }

    @Test func removingTheItemByHandTurnsTheMenuBarOff() {
        let s = state()
        s.menuBarInserted = false
        #expect(!s.showInMenuBar)
    }
}
