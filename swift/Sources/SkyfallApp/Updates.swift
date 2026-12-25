import Combine
import Foundation

// ---------------------------------------------------------------------------
// Updates — the steps of replacing the app with a newer version
//
// Iris does not update itself: it has no update check, no update window and
// no menu item, and Settings says so. Nothing delivers a new version to an
// installed copy yet: that is not built, here or in Headmaster, whose launcher
// only opens a copy that is already installed.
//
// What stays here is the order an update has to keep (check, download and
// verify, stop everything, replace, and pick up again when that fails), with
// its tests, for whoever hands Iris a version to install.
// ---------------------------------------------------------------------------

/// A newer version. `prepare` downloads and verifies it, and returns the step
/// that replaces the app and relaunches.
struct FoundUpdate {
    var version: String
    var prepare: @MainActor () async throws -> (@MainActor () async throws -> Void)
}

@MainActor
final class UpdateModel: ObservableObject {
    enum State: Equatable {
        case idle
        case checking
        case upToDate
        case available(String)
        case installing(String)
        case failed(String)
    }

    @Published private(set) var state: State = .idle
    /// The version on offer, also after "Later".
    @Published private(set) var available: String?

    /// Stop everything the app is doing; the old copy is about to go.
    var beforeInstall: (() -> Void)?
    /// The old version stays: pick up where `beforeInstall` stopped.
    var installFailed: (() -> Void)?

    private let find: @MainActor () async throws -> FoundUpdate?
    private var found: FoundUpdate?

    init(find: @escaping @MainActor () async throws -> FoundUpdate?) {
        self.find = find
    }

    static var installedVersion: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }

    private var isBusy: Bool {
        switch state {
        case .checking, .installing: return true
        default: return false
        }
    }

    /// Look for a newer version. A quiet check reports only a version it
    /// found: being offline is nothing to tell anybody.
    func check(quietly: Bool = false) async {
        guard !isBusy else { return }
        if !quietly { state = .checking }
        do {
            let update = try await find()
            // An installation or a check asked for meanwhile goes first.
            if quietly, isBusy { return }
            found = update
            available = update?.version
            if let update {
                state = .available(update.version)
            } else {
                state = quietly ? .idle : .upToDate
            }
        } catch {
            if !quietly { state = .failed(error.localizedDescription) }
        }
    }

    func install() async {
        guard !isBusy, let update = found else { return }
        // One use only: a second try starts with a new check.
        found = nil
        state = .installing(update.version)
        var stopped = false
        do {
            let replace = try await update.prepare()
            beforeInstall?()
            stopped = true
            try await replace()
        } catch {
            if stopped { installFailed?() }
            state = .failed(error.localizedDescription)
        }
    }
}
