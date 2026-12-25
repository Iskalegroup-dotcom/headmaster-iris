import Foundation

// ---------------------------------------------------------------------------
// Text the model writes itself
//
// "Draft a note about the team meeting" gives no words to type. The request
// asks for a text of a kind or about a topic, so the model writes a short one
// and it goes into something new: a note, a mail, a document made for it.
// Read from the request by rule, and only from a request to write: one that
// gives the words ("a note that says red shoes") has them typed as they are.
// ---------------------------------------------------------------------------

/// The part of a request that asks for a text without giving its words.
struct ComposeRequest: Equatable {
    /// As it stands in the request, with every "and" and comma of its topic.
    var text: String
    /// What is to be written: "note", "email", "poem"; "text" when not said.
    var kind: String
    /// What the request says ahead of it, from the text before this one on.
    var before = ""
}

/// How the history calls the step that typed a composed text. The text itself
/// can be long and have lines and quotes in it.
public let COMPOSED_STEP = "write the composed text"

/// Room for about 100 words.
let COMPOSE_MAX_OUTPUT_TOKENS = 200

/// What an app has a "New …" control for. Asking for one is asking for the
/// control, unless the request also says what to write.
private let itemKinds: Set<String> = ["note", "memo", "email", "mail", "message", "document", "reminder"]
private let textKinds: Set<String> = [
    "letter", "list", "checklist", "agenda", "plan", "outline", "report", "essay", "article", "poem", "haiku", "story",
    "speech", "toast", "post", "tweet", "announcement", "invitation", "invite", "apology", "paragraph", "description",
    "proposal", "statement", "introduction", "intro", "bio", "recipe", "joke", "song", "review", "update", "card",
    "greeting", "blurb", "caption", "schedule", "itinerary", "script",
]
/// These are about a text the model is not shown: it would make things up.
private let secondHandKinds: Set<String> = [
    "reply", "response", "answer", "summary", "recap", "translation", "transcript", "copy",
]

/// Words a request to write may start with. Any other one makes "draft" or
/// "write" something else: "open the draft about …", "the email I write …".
private let leadIns: Set<String> = [
    "please", "can", "could", "would", "will", "you", "we", "i", "d", "want", "need", "like", "to", "have", "it", "let",
    "s", "get", "go", "ahead", "and", "then", "now", "also", "just", "help", "me", "us", "hey", "hi", "ok", "okay", "so",
    "iris", "there",
]
private let articles: Set<String> = ["a", "an", "the", "some", "my", "our", "another"]
/// They say no more than the "New …" control does.
private let plainWords: Set<String> = articles.union(["new", "blank", "empty", "e", "me", "us", "one", "draft"])
private let topicWords: Set<String> = [
    "about", "on", "regarding", "concerning", "for", "of", "explaining", "describing", "announcing", "inviting",
    "thanking", "asking", "telling", "reminding", "congratulating", "apologizing", "apologising",
]
/// What can follow the thing to write. After any other word the thing is not
/// what "write" is about: "write the update is ready".
private let joiningWords: Set<String> = topicWords.union([
    "to", "with", "that", "in", "into", "from", "where", "which", "who", "as", "by", "using", "when", "why", "how",
    "because", "between", "please", "now",
])
private let people: Set<String> = [
    "all", "everyone", "everybody", "him", "her", "them", "myself", "mom", "mum", "dad",
]
/// A part that starts with one of these is a step of its own, not more of the
/// topic.
private let stepVerbs: Set<String> = clickVerbs.union(undoingVerbs).union(creationWords.subtracting(["new"])).union([
    "open", "go", "switch", "show", "launch", "start", "choose", "send", "save", "share", "type", "write", "draft",
    "enter", "put", "search", "find", "turn", "move", "rename", "print", "copy", "paste", "reply", "forward", "scroll",
    "set", "pin", "flag", "mark", "then", "attach", "play", "insert", "export", "import", "install", "mute", "unmute",
    "hide", "minimize", "maximize", "restart", "undo", "redo",
])
/// These are as often a thing: "the budget and schedule", but "call Dana".
private let nounVerbs: Set<String> = [
    "call", "email", "text", "message", "post", "book", "order", "schedule", "record", "check", "stop", "pause", "skip",
    "upload", "download", "highlight",
]
private let objectWords: Set<String> = articles.union(["it", "this", "that", "these", "those", "them", "him", "her", "all"])

private let quoteRegex = try! NSRegularExpression(pattern: "[\"\u{201C}\u{201D}]|(^|\\s)['\u{2018}]\\S|:\\s")

private func isCapitalized(_ word: String, in text: String) -> Bool {
    text.split { !$0.isLetter && !$0.isNumber }.contains { $0.lowercased() == word && $0.first?.isUppercase == true }
}

/// What a part asks to write; nil when it asks for something else or gives
/// the words.
private func composedKind(_ part: String) -> String? {
    let said = words(part)
    guard let start = said.firstIndex(where: { !leadIns.contains($0) }),
        quoteRegex.firstMatch(in: part, range: NSRange(part.startIndex..., in: part)) == nil,
        Set(said).isDisjoint(with: ["say", "says", "saying", "reads"]), namedFieldText(part) == nil
    else { return nil }
    let verb = said[start]
    var rest = Array(said[(start + 1)...])
    let end = rest.firstIndex(where: joiningWords.contains) ?? rest.count
    let head = rest[..<end]
    guard Set(head).isDisjoint(with: secondHandKinds),
        !zip(said, said.dropFirst()).contains(where: { $0 == "this" && (kindWords.contains($1) || textKinds.contains($1)) }),
        !rest.prefix { $0 != "about" }.contains(where: { ["called", "named", "titled"].contains($0) })
    else { return nil }

    if ["draft", "write", "compose"].contains(verb), let first = rest.first,
        ["something", "anything", "about"].contains(first) { return "text" }
    let kind = head.last { itemKinds.contains($0) || textKinds.contains($0) }
    if verb == "draft" { return kind ?? (head.contains(where: articles.contains) ? "text" : nil) }

    let topic = rest.firstIndex(where: topicWords.contains).map { $0 + 1 < rest.count } ?? false
    guard let object = writtenObject(head, in: part) else { return nil }
    if object.contains("draft") {
        // "Make a draft of the speech" is a draft too, but "a new draft" is
        // the control for one and "the draft" is there already.
        let isNew = ["make", "create", "prepare", "start"].contains(verb) && topic
            && Set(object).isDisjoint(with: ["the", "my", "our"])
        guard isNew || verb == "write" || verb == "compose" else { return nil }
        return kind ?? (object.contains(where: articles.contains) ? "text" : nil)
    }
    guard verb == "write" || verb == "compose", let kind else { return nil }
    // "With the subject Notes on Rome": that is all the subject's.
    if let subject = rest.firstIndex(of: "subject") { rest = Array(rest[..<subject]) }
    let hasTopic = rest.firstIndex(where: topicWords.contains).map { $0 + 1 < rest.count } ?? false
    guard itemKinds.contains(kind) else { return hasTopic || head.contains(where: articles.contains) ? kind : nil }
    // "A short thank you message to the team", but not "a quick note to buy
    // milk": that is what the note says, also with "about" further on.
    var isAddressed = true
    if end + 1 < rest.count, rest[end] == "to" {
        let next = rest[end + 1]
        isAddressed = isCapitalized(next, in: part) || articles.contains(next) || people.contains(next)
    }
    if !isAddressed, !hasTopic || ["note", "memo", "reminder"].contains(kind) { return nil }
    return hasTopic || object.contains(where: { !plainWords.contains($0) && $0 != kind }) ? kind : nil
}

/// The thing that is to be written, "a short poem", when that is all there is
/// between the verb and what joins on. "Write can you send me the report" and
/// "write the update is ready" give the words.
private func writtenObject(_ head: ArraySlice<String>, in part: String) -> [String]? {
    var object = Array(head.drop { ["me", "us", "up", "down", "out"].contains($0) })
    // "Write Dana a letter", "write my boss an email".
    if let first = object.first, let article = object.dropFirst().firstIndex(where: ["a", "an", "another"].contains),
        article == 1 && (people.contains(first) || isCapitalized(first, in: part))
            || article == 2 && ["my", "our", "the"].contains(first) {
        object = Array(object[article...])
    }
    guard let first = object.first, let last = object.last,
        last == "draft" || itemKinds.contains(last) || textKinds.contains(last),
        !object.dropFirst().contains(where: articles.contains),
        object.count == 1 || !stepVerbs.union(leadIns).contains(first)
    else { return nil }
    return object
}

/// True when a part is a step of its own and not more of the topic before it.
private func startsStep(_ part: String, after topic: String) -> Bool {
    let said = Array(words(part).drop { ["also", "please", "just", "now", "finally"].contains($0) })
    guard let verb = said.first else { return false }
    let next = said.dropFirst().first
    if nounVerbs.contains(verb) {
        return next.map { objectWords.contains($0) || isCapitalized($0, in: part) } ?? false
    }
    // "The price and share of the market", "Sam and Mark".
    guard stepVerbs.contains(verb), next != "of",
        !(verb == "mark" && isCapitalized(verb, in: part) && !["it", "this", "that", "as", "all"].contains(next))
    else { return false }
    // "Say I am late and save me a seat" goes on with the words.
    if topic.range(of: sayPattern, options: [.regularExpression, .caseInsensitive]) != nil, next == "me" || next == "us" {
        return false
    }
    // "How to save and share files": what the text is about.
    let isHowTo = zip(words(topic), words(topic).dropFirst()).contains { $0 == "how" && $1 == "to" }
    return !isHowTo || clickVerbs.contains(verb) || ["send", "reply", "forward", "attach", "write", "draft"].contains(verb)
        || ["it", "this", "that"].contains(next) || appToOpen(part, appName: nil, done: []) != nil
}

/// The texts a request wants written, in order, when it gives no words for
/// them.
func composeRequests(_ goal: String) -> [ComposeRequest] {
    let parts = goalParts(goal, payload: nil)
    var found: [ComposeRequest] = []
    var from = goal.startIndex, before = goal.startIndex
    var index = 0
    while index < parts.count, var span = goal.range(of: parts[index], range: from..<goal.endIndex) {
        let kind = composedKind(parts[index])
        index += 1
        if let kind {
            // "About the budget and the trip, in two lines" is one topic, and
            // "and say I am late" gives the words for it.
            while index < parts.count, let more = goal.range(of: parts[index], range: span.upperBound..<goal.endIndex),
                words(parts[index]).first == "say"
                    || !words(String(goal[span.upperBound..<more.lowerBound])).contains("then"),
                !startsStep(parts[index], after: String(goal[span])) {
                span = span.lowerBound..<more.upperBound
                index += 1
            }
            found.append(ComposeRequest(text: String(goal[span]), kind: kind, before: String(goal[before..<span.lowerBound])))
            before = span.upperBound
        }
        from = span.upperBound
    }
    return found
}

/// The first of them.
func composeRequest(_ goal: String) -> ComposeRequest? { composeRequests(goal).first }

private let sayPattern = "(?:, | and | then )(?:also |please |just )?say (?:that (?=(?:i|we|you|he|she|they|it|the|my|our)\\b))?"
private let appPhraseRegex = try! NSRegularExpression(pattern: " (?:in|into|using) (?:the |my )?(?=\\S)", options: [.caseInsensitive])

extension ComposeRequest {
    /// Where the request goes on with "and say …".
    private var sayRange: Range<String.Index>? { text.range(of: sayPattern, options: [.regularExpression, .caseInsensitive]) }

    /// The words it gives after all: "an email to Tom about lunch and say I
    /// will be there". They are typed as they are.
    var givenWords: String? {
        guard let words = sayRange.map({ text[$0.upperBound...] }) else { return nil }
        let given = words.trimmingCharacters(in: CharacterSet(charactersIn: "\"\u{201C}\u{201D} "))
        return given.isEmpty ? nil : given
    }

    /// The app it names for the text, "a poem about rain in TextEdit", and
    /// where it says so. "The weather in Paris" and "trends in music" are
    /// topics: past the topic word the name has to be written as one, and last.
    private var appPhrase: (app: AppRef, range: Range<String.Index>)? {
        let asked = text[..<(sayRange?.lowerBound ?? text.endIndex)]
        let topic = asked.range(of: " (?:about|on|regarding|concerning|for|of) ", options: [.regularExpression, .caseInsensitive])?
            .lowerBound ?? asked.endIndex
        let matches = appPhraseRegex.matches(in: text, range: NSRange(asked.startIndex..<asked.endIndex, in: text))
        for match in matches.reversed() {
            guard let phrase = Range(match.range, in: text) else { continue }
            let rest = asked[phrase.upperBound...].split(separator: " ")
            for count in stride(from: min(3, rest.count), to: 0, by: -1) {
                let name = rest[..<count].joined(separator: " ").trimmingCharacters(in: .punctuationCharacters)
                let saysApp = count < rest.count && rest[count] == "app"
                let end = saysApp ? rest[count].endIndex : rest[count - 1].endIndex
                let isLast = end == asked.endIndex || asked[end...].hasPrefix(" and ") || rest[count - 1].hasSuffix(",")
                guard phrase.lowerBound < topic || isLast && (saysApp || name.first?.isUppercase == true),
                    let app = AppIndex.shared.resolve(name).singleApp, !words(name).isEmpty,
                    Set(words(name)).isSubset(of: words(app.name))
                else { continue }
                return (app, phrase.lowerBound..<end)
            }
        }
        return nil
    }

    var app: AppRef? { appPhrase?.app }

    /// The request without the app, which is no part of the topic.
    var asked: String {
        appPhrase.map { text.replacingCharacters(in: $0.range, with: "") } ?? text
    }

    var mailFields: [FieldText] {
        let end = asked.range(of: sayPattern, options: [.regularExpression, .caseInsensitive])?.lowerBound
        return mailFieldTexts(String(asked[..<(end ?? asked.endIndex)]))
    }

    /// True when the request wants it in this app: it names it here, or a
    /// step before this text was to open it.
    func isAsked(in name: String?) -> Bool {
        guard let name, !words(name).isEmpty else { return false }
        return name == app?.name || Set(words(name)).isSubset(of: words(before))
            || goalParts(before, payload: nil).contains { appToOpen($0, appName: nil, done: [])?.name == name }
    }
}

/// True when the request starts with a text to write. The planner takes it
/// from the first step: deciding on it as one click or one typing goes wrong.
public func startsWithComposing(_ task: String) -> Bool {
    guard let composing = composeRequest(task) else { return false }
    return goalParts(task, payload: composing.text).first == composing.text
}

// ---------------------------------------------------------------------------
// Where it goes
// ---------------------------------------------------------------------------

private let writtenThings: Set<String> = [
    "note", "memo", "message", "email", "mail", "document", "doc", "page", "entry", "draft", "reminder",
]

/// What a control makes that can be written in: "note" for "New Note", "" for
/// a bare "Compose". nil for "New Folder" and all others.
private func madeByControl(_ label: String) -> String? {
    let label = words(label)
    if label == ["compose"] { return "" }
    guard label.count == 2, ["new", "add", "create", "compose"].contains(label[0]), writtenThings.contains(label[1])
    else { return nil }
    return label[1]
}

/// Things that go by one name in "New …" controls, and the app that has them.
private func home(of kind: String) -> (things: Set<String>, app: String) {
    switch kind {
    case "email", "mail": return (["email", "mail", "message", ""], "Mail")
    case "message": return (["message", ""], "Messages")
    case "reminder": return (["reminder"], "Reminders")
    case "document": return (["document", "doc", "page"], "Notes")
    default: return (["note", "memo"], "Notes")
    }
}

extension ComposeRequest {
    private var home: (things: Set<String>, app: String) { SkyfallCore.home(of: kind) }

    /// "Open Notes and write an email": in Notes, then. A poem or a message
    /// can be written in any app that has something to write in.
    private func fits(_ made: String, isAskedFor: Bool) -> Bool {
        home.things.contains(made)
            || isAskedFor || made != "reminder" && !["note", "memo", "email", "mail", "reminder"].contains(kind)
    }

    private func isAskedFor(_ done: [String], appName: String?) -> Bool {
        isAsked(in: appName) || isAsked(in: done.last { $0.hasPrefix("open ") }.map { String($0.dropFirst(5)) })
    }

    /// True while the app it names is still to be opened.
    private func needsApp(_ done: [String], appName: String?) -> AppRef? {
        app.flatMap { $0.name == appName || done.contains("open \($0.name)") ? nil : $0 }
    }

    /// True when a finished step made something new for the text. An answer or
    /// a forwarded mail is a draft of its own as well. What was there before
    /// the last change of app does not count, nor does a new item that was
    /// left for an old one or that has another text of the request in it.
    func hasRoom(_ done: [String], elements: [Element], appName: String?) -> Bool {
        guard needsApp(done, appName: appName) == nil else { return false }
        let since = done.lastIndex { $0.hasPrefix("open ") }.map { done[($0 + 1)...] } ?? done[...]
        func made(_ step: String) -> String? {
            guard step.hasPrefix("click ") else { return nil }
            let label = String(step.dropFirst(6))
            return madeByControl(label)
                ?? (["new", "reply", "reply all", "forward"].contains(plainText(label)) ? "" : nil)
        }
        guard let last = since.lastIndex(where: { made($0) != nil }), let thing = made(since[last]) else { return false }
        let ownFields = mailFields.map(\.text)
        return !since[(last + 1)...].contains { step in
            if let typed = typedText(step) {
                return !ownFields.contains(typed) && !fits(thing, isAskedFor: isAskedFor(done, appName: appName))
            }
            return elements.contains {
                ["AXRow", "AXCell", "AXLink", "AXStaticText"].contains($0.role) && hasClicked($0.label, [step])
            }
        }
    }

    /// The step that makes something new to write in: the control for it, or
    /// the app that has one. nil when there is neither: the text never goes
    /// into what is open already.
    func roomStep(_ done: [String], elements: [Element], appName: String?, menus: () -> [Element]) -> NextStep? {
        if let app = needsApp(done, appName: appName) { return .open(app) }
        let isAskedFor = isAskedFor(done, appName: appName)
        func control(in elements: [Element]) -> Element? {
            let fitting = elements.filter { $0.enabled && !isTextField($0.role) && $0.role != "AXStaticText" }
                .compactMap { element in madeByControl(element.label).map { (element, $0) } }
            return (fitting.first { home.things.contains($0.1) }
                ?? fitting.first { fits($0.1, isAskedFor: isAskedFor) })?.0
        }
        if let button = control(in: elements) { return .click(button) }
        let commands = menus()
        if let command = control(in: commands)
            ?? (fits("", isAskedFor: isAskedFor) ? commands.first { $0.enabled && words($0.label) == ["new"] } : nil) {
            return .click(command)
        }
        guard !isAskedFor, let app = AppIndex.shared.resolve(home.app).singleApp, app.name != appName else { return nil }
        return .open(app)
    }
}

/// The field for the text itself, when one is called that. An editor without
/// a name goes by what is in it, and an empty one is not on the list: the text
/// then goes to the cursor, which is in what was just made.
func bodyField(_ elements: [Element]) -> Element? {
    let fields = elements.filter { element in
        let label = words(element.label)
        return element.enabled && isTextField(element.role) && label.count <= 3 && !label.contains("search")
            && !Set(label).isDisjoint(with: ["body", "message", "imessage", "content"])
    }
    return fields.first { $0.role == "AXTextArea" } ?? fields.first
}

// ---------------------------------------------------------------------------
// Writing it
// ---------------------------------------------------------------------------

func composePrompt(_ composing: ComposeRequest) -> String {
    let isList = ["list", "checklist", "agenda", "schedule", "itinerary"].contains(composing.kind)
    let form = composing.kind == "reminder" ? "one line of at most 10 words"
        : isList ? "one item per line and nothing else, at most 10 items" : "a few short sentences, at most 60 words"
    // Asked to "draft something", the model asks back what about.
    let isOpen = composing.kind == "text"
        && Set(words(composing.asked)).isDisjoint(with: topicWords.union(["to"]).union(articles))
    let request = isOpen ? "Write a short friendly note about the day ahead" : composing.asked
    return """
    Write the text this request asks for, ready to use. Reply with only the text: \(form). \
    Use plain text without a title, markdown or [brackets]. Do not invent names, dates, numbers or attachments. \
    If the request leaves something open, keep the text general and do not ask back.

    Request: \(request)
    Text:
    """
}

private let listMarkRegex = try! NSRegularExpression(pattern: "^\\s*(?:[-*\u{2022}\u{2013}]|\\d{1,2}[.)])\\s+")
private let placeholderRegex = try! NSRegularExpression(pattern: "\\s*\\[[^\\]\\n]*\\]")
private let headingRegex = try! NSRegularExpression(pattern: "^\\s*(?:#+\\s*|subject:.*$|text:\\s*)", options: [.caseInsensitive])

/// The model's reply as text to type. Apps continue a list on their own, so
/// marks at the start of a line would come out twice, and a tab would leave
/// the field.
func cleanComposed(_ reply: String) -> String {
    func strip(_ regex: NSRegularExpression, _ text: String) -> String {
        regex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "")
    }
    let lines = reply.replacingOccurrences(of: "\t", with: " ").components(separatedBy: .newlines).compactMap { line -> String? in
        if line.hasPrefix("```") { return nil }
        let text = strip(placeholderRegex, strip(headingRegex, strip(listMarkRegex, line)))
            .replacingOccurrences(of: "**", with: "")
            .filter { !$0.unicodeScalars.contains { $0.properties.generalCategory == .control } }
            .trimmingCharacters(in: .whitespaces)
        // Nothing left but what was taken out.
        return text.isEmpty && !line.trimmingCharacters(in: .whitespaces).isEmpty ? nil : text
    }
    let text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    let isQuoted = text.count > 2 && text.hasPrefix("\"") && text.hasSuffix("\"") && text.filter { $0 == "\"" }.count == 2
    return isQuoted ? String(text.dropFirst().dropLast()) : text
}

/// The text the model writes for a request; nil when it writes none.
func composeText(_ composing: ComposeRequest, model: any Model) throws -> String? {
    if let given = composing.givenWords { return given }
    let text = cleanComposed(try model.generate(composePrompt(composing), maxTokens: COMPOSE_MAX_OUTPUT_TOKENS))
    return text.isEmpty || text.lowercased() == "none" ? nil : text
}

/// A composed text for a field that takes one line, where a line break would
/// submit it.
public func onOneLine(_ text: String) -> String {
    let lines = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    let isList = lines.count > 2 && lines.allSatisfy { !($0.last.map { ".!?,;:".contains($0) } ?? true) }
    return lines.joined(separator: isList ? ", " : " ")
}
