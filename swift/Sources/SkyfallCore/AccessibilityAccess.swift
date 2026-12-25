import ApplicationServices
import Foundation

/// Accessibility access as macOS 27.3 grants it: to every app ("System & App
/// Protection Override") or only to the apps the user picks.
/// `AXIsProcessTrusted()` is true for either, so it cannot say that setup is done.
public enum AccessibilityAccess {
    /// macOS 27.3 split the permission and renamed its pane.
    public static var isSplit: Bool {
        if #available(macOS 27.3, *) { return true }
        return false
    }

    /// The pane that grants access to every app, as this macOS names it.
    public static var paneName: String {
        isSplit ? "System & App Protection Override" : "Device Control and Data Access"
    }

    public enum Level: Equatable, Sendable {
        case none, someApps, allApps
    }

    /// What macOS grants this running copy, asked again on every call: its
    /// header says not to keep the answer, access can change at any time.
    ///
    /// Only macOS's own answer counts as access to every app. Trying to read
    /// the running apps cannot prove it (they may be exactly the ones the user
    /// picked), nor can permission to post events, which macOS can grant apart.
    public static func level() -> Level {
        level(allApps: isGrantedForAllApps(), anyApp: AXIsProcessTrusted())
    }

    static func level(allApps: Bool, anyApp: Bool) -> Level {
        allApps ? .allApps : anyApp ? .someApps : .none
    }

    /// Whether Skyfall may read and control every app.
    public static func isGrantedForAllApps() -> Bool { check(prompt: false) }

    /// Ask for access to every app. Up to 27.2 macOS shows its dialog; from
    /// 27.3 it shows none to an app without Apple's assistive entitlement.
    public static func requestForAllApps() { _ = check(prompt: true) }

    private static func check(prompt: Bool) -> Bool {
        // The literal is the C constant kAXTrustedCheckOptionPrompt; importing
        // it as a var would trip Swift 6's shared-mutable-state check.
        var options: [CFString: Any] = ["AXTrustedCheckOptionPrompt" as CFString: prompt]
        if let target = systemConstant("kAXTrustedCheckOptionTargetBundleIdentifier"),
            let allApps = systemConstant("kAXTrustedCheckTargetAllApplications") {
            options[target] = allApps
        }
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    /// A CFString constant of the running macOS, or nil before 27.3. Looked up
    /// by name because the SDKs before Xcode 27.3 do not declare it.
    static func systemConstant(_ name: String) -> CFString? {
        // -2 is RTLD_DEFAULT, a macro Swift does not import.
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
        return symbol.load(as: Optional<Unmanaged<CFString>>.self)?.takeUnretainedValue()
    }
}
