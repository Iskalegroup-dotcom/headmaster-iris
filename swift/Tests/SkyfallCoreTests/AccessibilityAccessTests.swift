import Testing
@testable import SkyfallCore

@Suite struct AccessibilityAccessTests {
    @Test func findsTheAllAppsConstantsWhereMacOSHasThem() {
        for name in ["kAXTrustedCheckOptionTargetBundleIdentifier", "kAXTrustedCheckTargetAllApplications"] {
            #expect((AccessibilityAccess.systemConstant(name) != nil) == AccessibilityAccess.isSplit)
        }
        #expect(AccessibilityAccess.systemConstant("kAXNoSuchConstant") == nil)
    }

    @Test func tellsNoAccessSomeAppsAndAllAppsApart() {
        #expect(AccessibilityAccess.level(allApps: false, anyApp: false) == .none)
        #expect(AccessibilityAccess.level(allApps: false, anyApp: true) == .someApps)
        #expect(AccessibilityAccess.level(allApps: true, anyApp: true) == .allApps)
        // The answer for every app stands on its own.
        #expect(AccessibilityAccess.level(allApps: true, anyApp: false) == .allApps)
    }
}
