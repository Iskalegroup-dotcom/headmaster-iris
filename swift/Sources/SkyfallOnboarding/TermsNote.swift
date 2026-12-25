import SkyfallL10n
import SwiftUI

/// The Headmaster terms. The license texts themselves ship in the app's Resources.
public let HEADMASTER_TERMS_URL = URL(string: "https://www.headmaster.app/terms")!

/// The quiet line beside a Download button, in setup and in Settings.
public struct TermsNote: View {
    @Environment(\.l10n) private var l10n

    public init() {}

    public var body: some View {
        Text(Self.text(l10n: l10n))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// The sentence, with "Headmaster Terms" as the link.
    static func text(l10n: L10n) -> AttributedString {
        let source = l10n.format("terms.download", table: .common, HEADMASTER_TERMS_URL.absoluteString)
        return (try? AttributedString(markdown: source)) ?? AttributedString(source)
    }
}
