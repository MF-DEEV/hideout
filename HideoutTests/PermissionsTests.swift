import Testing

@testable import Hideout

struct ScreenRecordingCheckTests {
    private static func window(owner: String, pid: Int32, name: String?) -> WindowInfo {
        WindowInfo(
            number: 1, ownerName: owner, ownerPID: pid, bundleID: nil, name: name, layer: 0, alpha: 1,
            onScreen: true, sharingState: 1, x: 0, y: 0, width: 100, height: 100)
    }

    @Test(arguments: Fixtures.windowListNames)
    func recordedSessionsProveTheGrant(fixture: String) throws {
        let frames = try Fixtures.frames(fixture)
        #expect(!frames.isEmpty)
        for frame in frames {
            #expect(ScreenRecordingCheck.evidence(in: frame.windows, ownPID: 1) == true)
        }
    }

    @Test(arguments: Fixtures.windowListNames)
    func sameSessionsWithoutTitlesShowNoGrant(fixture: String) throws {
        for frame in try Fixtures.frames(fixture) {
            let untitled = frame.windows.map {
                var w = $0; w.name = w.ownerName == "Window Server" ? w.name : ""; return w
            }
            #expect(ScreenRecordingCheck.evidence(in: untitled, ownPID: 1) == false)
        }
    }

    @Test func ownWindowsDontCount() {
        let windows = [
            Self.window(owner: "Hideout", pid: 42, name: "Hideout Settings"),
            Self.window(owner: "Finder", pid: 7, name: ""),
        ]
        #expect(ScreenRecordingCheck.evidence(in: windows, ownPID: 42) == false)
    }

    @Test func windowServerTitlesDontCount() {
        let windows = [Self.window(owner: "Window Server", pid: 399, name: "Menubar")]
        #expect(ScreenRecordingCheck.evidence(in: windows, ownPID: 42) == nil)
    }

    @Test func emptyListGivesNoEvidence() {
        #expect(ScreenRecordingCheck.evidence(in: [], ownPID: 42) == nil)
    }

    @Test(arguments: [
        (Bool?.some(true), false, PermissionStatus.granted),
        (true, true, .granted),
        (false, true, .needsRelaunch),
        (false, false, .missing),
        (nil, true, .granted),
        (nil, false, .missing),
    ])
    func statusCombinesEvidenceAndPreflight(evidence: Bool?, preflight: Bool, expected: PermissionStatus) {
        #expect(ScreenRecordingCheck.status(evidence: evidence, preflight: preflight) == expected)
    }
}

struct FocusShortcutsTests {
    @Test func bothInstalled() {
        let list = "Hideout Focus Off\nSomething Else\nHideout Focus On\n"
        #expect(FocusShortcuts.missing(in: list).isEmpty)
    }

    @Test func oneMissing() {
        #expect(FocusShortcuts.missing(in: "Hideout Focus On\n") == ["Hideout Focus Off"])
    }

    @Test func noneInstalled() {
        #expect(FocusShortcuts.missing(in: "") == FocusShortcuts.names)
    }

    @Test func similarNamesDontCount() {
        #expect(FocusShortcuts.missing(in: "Hideout Focus On copy\nHideout Focus Off 2") == FocusShortcuts.names)
    }
}

@MainActor
struct PermissionsModelTests {
    @Test func startsUnknownAndNotAllGranted() {
        let model = PermissionsModel()
        #expect(model.screenRecording == .unknown)
        #expect(!model.allGranted)
        #expect(model.status(of: .focusShortcuts) == .unknown)
    }
}

struct SettingsPaneTests {
    @Test func panesFollowThePlan() {
        #expect(
            SettingsPane.allCases.map(\.rawValue) == [
                "general", "detection", "quiet", "curtain", "watch", "permissions", "about",
            ])
    }

    @Test func noPlaceholderPanesLeft() {
        #expect(SettingsPane.allCases.allSatisfy { $0.upcoming == nil })
    }
}
