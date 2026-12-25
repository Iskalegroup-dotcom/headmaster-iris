import Foundation
import SkyfallCore
import SkyfallL10n
import Testing
@testable import SkyfallOnboarding

@MainActor
@Suite struct PermissionsTests {
    private final class Calls: @unchecked Sendable {
        var prompts = 0
        var panes: [String] = []
    }

    private func make(dialog: Bool) -> (Permissions, Calls) {
        let (permissions, calls) = (Permissions(), Calls())
        permissions.dialogPollInterval = .milliseconds(1)
        permissions.isAccessibilityTrusted = { false }
        permissions.promptForAccessibility = { calls.prompts += 1 }
        permissions.isAccessibilityDialogVisible = { dialog }
        permissions.openPane = { calls.panes.append($0) }
        return (permissions, calls)
    }

    @Test func opensThePaneWhenNoDialogComesUp() async {
        let (permissions, calls) = make(dialog: false)
        await permissions.requestAccessibility()
        #expect(calls.prompts == 1)
        #expect(calls.panes.count == 1)
        #expect(calls.panes.first?.hasSuffix("?Privacy_Accessibility") == true)
    }

    @Test func leavesTheDialogUncoveredThenOpensThePaneOnASecondClick() async {
        let (permissions, calls) = make(dialog: true)
        await permissions.requestAccessibility()
        #expect(calls.panes.isEmpty)
        await permissions.requestAccessibility()
        #expect(calls.prompts == 1)
        #expect(calls.panes.count == 1)
    }

    @Test func theStepsMatchThePaneOfEachMacOS() {
        #expect(Permissions.accessibilitySteps(isSplit: true).contains("System & App Protection Override"))
        #expect(!Permissions.accessibilitySteps(isSplit: true).contains("Turn on"))
        #expect(Permissions.accessibilitySteps(isSplit: false).contains("Device Control and Data Access"))
    }

    /// Only macOS's answer "some apps" may be told as that; without any
    /// access the text must not claim there is some.
    @Test func onlyPartialAccessIsCalledPartial() {
        for (l10n, partial) in [(L10n.english, "only some apps"), (.chinese, "部分 App")] {
            #expect(Permissions.accessibilitySteps(.someApps, l10n: l10n).contains(partial))
            for isSplit in [true, false] {
                #expect(!Permissions.accessibilitySteps(.none, isSplit: isSplit, l10n: l10n).contains(partial))
            }
        }
    }

    /// An entry of an earlier copy: every text says how to replace it.
    @Test func everyStateSaysHowToReplaceAnOldEntry() {
        for isSplit in [true, false] {
            for level in [AccessibilityAccess.Level.none, .someApps] {
                let english = Permissions.accessibilitySteps(level, isSplit: isSplit, l10n: .english)
                #expect(english.contains("−") && english.contains("relaunch"))
                let chinese = Permissions.accessibilitySteps(level, isSplit: isSplit, l10n: .chinese)
                #expect(chinese.contains("“−”") && chinese.contains("重新打开"))
            }
        }
    }

    @Test func relaunchIsOfferedWhereItCanHelp() {
        #expect(!Permissions.offersAccessibilityRelaunch(.none, asked: false))
        #expect(Permissions.offersAccessibilityRelaunch(.none, asked: true))
        #expect(Permissions.offersAccessibilityRelaunch(.someApps, asked: false))
        #expect(!Permissions.offersAccessibilityRelaunch(.allApps, asked: true))
    }

    @Test func onlyAccessToAllAppsFinishesSetup() {
        for (level, done) in [(AccessibilityAccess.Level.none, false), (.someApps, false), (.allApps, true)] {
            let snapshot = PermissionSnapshot(accessibility: level, screenRecording: true, microphone: false)
            #expect(snapshot.accessibility == done)
            #expect(snapshot.isSatisfied == done)
        }
    }
}
