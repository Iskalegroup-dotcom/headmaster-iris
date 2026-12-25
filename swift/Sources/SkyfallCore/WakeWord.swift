import Foundation

/// The word that opens a spoken request. Fixed: there is no setting for it.
///
/// The word is for the ear only. It is taken off before the request is read,
/// so the parser and the model get the request as they always did.
public enum WakeWord {
    public static let word = "iris"

    /// What a speech recogniser may write for it, in one word.
    public static let heard: Set<String> = [
        "iris", "iriss", "irys", "eyeris", "airis",
    ]

    /// And in two, when it hears a gap in the middle.
    public static let heardInTwo: Set<[String]> = [
        ["i", "ris"], ["eye", "ris"],
    ]

    /// Also written for it, but people start sentences with these ("Irish music
    /// is great", "Iris's birthday"), so they count only right after a `call`.
    public static let heardAfterCall: Set<String> = ["irish", "iris's", "irises", "aris"]
    public static let heardInTwoAfterCall: Set<[String]> = [["i", "wrist"], ["eye", "wrist"]]
    static let calls: Set<String> = ["hey", "hi", "hello", "yo"]

    /// What people say before a name. Up to `maxOpeners` of them may come first.
    static let openers: Set<String> = [
        "hey", "hi", "hello", "yo", "ok", "okay", "oh", "um", "uh", "so", "well", "alright", "now", "please",
    ]
    static let maxOpeners = 2

    /// True when the transcript opens with the word ("Iris, open Notes",
    /// "Hey Iris open Notes"). The word later in a sentence does not count.
    public static func opens(_ text: String) -> Bool {
        request(in: text) != nil
    }

    /// What was asked after the word, in the speaker's own words and case
    /// ("Hey Iris, open Notes." gives "open Notes."). Empty when only the
    /// word was said; `nil` when the transcript does not open with it.
    public static func request(in text: String) -> String? {
        let words = leadingWords(text, limit: maxOpeners + 2)
        var index = 0
        while index < maxOpeners, index < words.count, openers.contains(words[index].word) {
            index += 1
        }
        guard index < words.count else { return nil }
        let called = index > 0 && calls.contains(words[index - 1].word)
        let one = words[index].word
        let two = index + 1 < words.count ? [one, words[index + 1].word] : []
        let end: String.Index
        if heard.contains(one) || (called && heardAfterCall.contains(one)) {
            end = words[index].end
        } else if heardInTwo.contains(two) || (called && heardInTwoAfterCall.contains(two)) {
            end = words[index + 1].end
        } else {
            return nil
        }
        let rest = text[end...].drop(while: { $0.isWhitespace || $0.isPunctuation })
        return rest.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The first words of the text, lowercased, each with where it ends.
    /// A word is letters and apostrophes; everything else separates.
    private static func leadingWords(_ text: String, limit: Int) -> [(word: String, end: String.Index)] {
        var words: [(word: String, end: String.Index)] = []
        var start: String.Index?
        var index = text.startIndex
        while index < text.endIndex, words.count < limit {
            let character = text[index]
            if character.isLetter || character == "'" || character == "\u{2019}" {
                if start == nil { start = index }
            } else if let begun = start {
                let word = spelled(text[begun..<index])
                // Quote marks alone are no word.
                if !word.isEmpty { words.append((word, index)) }
                start = nil
            }
            index = text.index(after: index)
        }
        if let begun = start, words.count < limit {
            let word = spelled(text[begun..<index])
            if !word.isEmpty { words.append((word, index)) }
        }
        return words
    }

    private static func spelled(_ word: Substring) -> String {
        word.lowercased()
            .replacingOccurrences(of: "\u{2019}", with: "'")
            .trimmingCharacters(in: CharacterSet(charactersIn: "'"))
    }
}
