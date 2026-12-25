import Foundation
import Testing
@testable import SkyfallCore

// ---------------------------------------------------------------------------
// Texts the model writes itself: which requests ask for one, and where it goes.
// ---------------------------------------------------------------------------

@Suite struct ComposeTests {
    @Test("A request for a text of a kind or about a topic is composed", arguments: [
        ("Open Notes and draft a note about the team meeting", "draft a note about the team meeting", "note"),
        ("Open note and have it draft something", "have it draft something", "text"),
        ("Open Notes and write a short thank you message to the team", "write a short thank you message to the team", "message"),
        ("Open Notes and draft a shopping list", "draft a shopping list", "list"),
        ("Write me a poem about rain", "Write me a poem about rain", "poem"),
        ("Compose an e-mail to Dana about lunch", "Compose an e-mail to Dana about lunch", "mail"),
        ("Create a draft of the speech", "Create a draft of the speech", "text"),
        ("Write a letter to my landlord", "Write a letter to my landlord", "letter"),
        ("Draft a list for sun, rain and snow and then open Mail", "Draft a list for sun, rain and snow", "list"),
        ("Draft an email to Dana about lunch and send it", "Draft an email to Dana about lunch", "email"),
        ("Write Dana a letter about the rent", "Write Dana a letter about the rent", "letter"),
        ("Create a draft email about lunch", "Create a draft email about lunch", "email"),
        ("Write a message to mom about dinner", "Write a message to mom about dinner", "message"),
        ("Draft a note about lunch with Sam and Mark", "Draft a note about lunch with Sam and Mark", "note"),
        ("Draft a note about the new office and new parking rules", "Draft a note about the new office and new parking rules", "note"),
        ("Write a note about how to save and share files", "Write a note about how to save and share files", "note"),
        ("Write a note about how to cook and send it", "Write a note about how to cook", "note"),
        ("Draft a note about the budget and schedule", "Draft a note about the budget and schedule", "note"),
        ("Draft an email to Dana about lunch and attach the menu", "Draft an email to Dana about lunch", "email"),
        ("Draft an email to Dana about lunch and mark it as unread", "Draft an email to Dana about lunch", "email"),
        ("Write a poem about rain and play some jazz", "Write a poem about rain", "poem"),
        ("Write a poem about rain and call Dana", "Write a poem about rain", "poem"),
    ])
    func composed(_ request: String, _ part: String, _ kind: String) {
        let composing = composeRequest(request)
        #expect(composing?.text == part)
        #expect(composing?.kind == kind)
    }

    @Test("A request that gives its words, or asks for something else, is not", arguments: [
        "Create a new note that says pick up the parcel", "write hello world", "Write good morning everyone",
        "Write a note saying the trip about Rome is off", "Write a new note called summer plans",
        "Write a note: milk and eggs", "Write a note \"about the trip\"", "Write a quick note to buy milk",
        "Write a new email to Dana with the subject Lunch", "Write a new email to Tom with the subject Notes on Rome",
        "Compose a new message", "Write a note", "Write the report in the title field",
        "Open the draft about the budget", "Find my note about the trip", "Show me the email I write about",
        "Reply to the invoice email and say I will pay on Friday", "Draft a summary of this page",
        "Write a review of this article", "Search for a poem about rain",
        "Write can you send me the report", "Write the update is ready for review", "Write I need a recipe for pancakes",
        "Write please send me the schedule for Monday", "Write a note to call Dana about the invoice",
        "Write a reminder to pay for parking", "Create a draft folder", "Make the draft bold", "Create a new draft",
        "Create a draft pull request", "Create a draft pull request for the login fix", "Start the draft",
        "Make the draft of the speech shorter",
    ])
    func notComposed(_ request: String) {
        #expect(composeRequest(request) == nil)
    }

    @Test("Words given after the topic are typed as they are", arguments: [
        ("Write an email to Tom about lunch and say I will be there at noon", "I will be there at noon"),
        ("Write a short message to Tom and say that I am running late", "I am running late"),
        ("Write a short message to Tom and say I am late and save me a seat", "I am late and save me a seat"),
        ("Write an email to Tom about lunch and say \"see you\" and send it", "see you"),
    ])
    func givenAfterTopic(_ request: String, _ given: String) throws {
        let composing = try #require(composeRequest(request))
        #expect(composing.givenWords == given)
        #expect(composing.mailFields == [FieldText(text: "Tom", field: "to")])
        // The model is not asked.
        #expect(try composeText(composing, model: SilentModel()) == given)
    }

    @Test("Only who the mail goes to is its recipient", arguments: [
        ("Draft an email to Dana and thank her for lunch", "Dana"), ("Write a short thank you email to Dana for dinner", "Dana"),
        ("Draft an email to Dana on the budget", "Dana"), ("Draft an email to Dana, keep it short", "Dana"),
        ("Draft an email to Anna and Mark about lunch", "Anna and Mark"), ("Draft an email to Anna, Tom, and Mark about lunch", "Anna, Tom, and Mark"),
        ("Draft an email to my boss and my wife about lunch", "my boss and my wife"),
        ("Draft an email to Dana, I was late for lunch", "Dana"), ("Draft an email to ask Dana about lunch", nil),
        ("Draft an email to the head of sales about lunch", "the head of sales"),
    ])
    func recipient(_ request: String, _ to: String?) {
        #expect(composeRequest(request)?.mailFields.map(\.text) == [to].compactMap { $0 })
    }

    @Test("The app named with the text is told from the topic")
    func namedApp() {
        for request in ["Write a poem about rain in TextEdit", "Write a poem in textedit about rain", "Write a poem about rain in the TextEdit app"] {
            #expect(composeRequest(request)?.app?.name == "TextEdit")
            #expect(composeRequest(request)?.asked == "Write a poem about rain")
        }
        for request in ["Write a poem about trends in music", "Write a poem about the weather in Paris", "Write a poem in two lines about rain"] {
            #expect(composeRequest(request)?.app == nil)
            #expect(composeRequest(request)?.asked == request)
        }
    }

    private func control(_ label: String, _ role: String = "AXButton") -> Element {
        Element(id: "?", role: role, label: label, x: 0, y: 0, width: 80, height: 20, enabled: true)
    }
    private var notes: [Element] {
        [control("New Folder"), control("New Note"), control("Search", "AXTextField"), control("Grocery list", "AXRow"),
         control("Rice, beans", "AXTextArea")]
    }

    private func plan(
        _ goal: String, _ done: [String], _ elements: [Element], app: String = "Notes", reply: String = "Dear all",
        menus: [String] = []
    ) throws -> PlannedStep {
        let model = SilentModel()
        model.reply = reply
        return try planNextStep(goal: goal, done: done, elements: elements, appName: app, model: model, menus: { menus.map { control($0, "AXMenuItem") } })
    }

    @Test("Something new is made first, then the text goes to its cursor, once")
    func inANewNote() throws {
        let goal = "Open Notes and draft a note about the team meeting"
        guard case .click(let new) = try plan(goal, ["open Notes"], notes).step else { Issue.record("no click"); return }
        #expect(new.label == "New Note")
        let typed = try plan(goal, ["open Notes", "click New Note"], notes)
        // Not into the field that shows the old note.
        guard case .type("Dear all", nil) = typed.step, typed.composed else { Issue.record("not typed"); return }
        guard case .complete = try plan(goal, ["open Notes", "click New Note", COMPOSED_STEP], notes).step
        else { Issue.record("not finished"); return }
    }

    @Test("An old note that was opened does not count as something new")
    func neverInAnOldNote() throws {
        let goal = "Open the grocery list and write a short poem about rain"
        guard case .click(let new) = try plan(goal, ["click Grocery list"], notes).step else { Issue.record("no click"); return }
        #expect(new.label == "New Note")
        guard case .stuck = try plan("Open Slack and write a poem about rain", ["open Slack"], [control("Text", "AXTextArea")], app: "Slack").step
        else { Issue.record("wrote into what was there"); return }
    }

    @Test("The control comes from a closed menu, or the app that has one is opened")
    func whereToWrite() throws {
        guard case .click(let new) = try plan("Draft a letter to the bank", [], [], app: "TextEdit", menus: ["Open…", "New"]).step
        else { Issue.record("no click"); return }
        #expect(new.label == "New")
        guard case .open(let app) = try plan("Draft an email about lunch", [], notes).step else { Issue.record("no app"); return }
        #expect(app.name == "Mail")
    }

    @Test("A mail is addressed first and its text goes into the body")
    func mail() throws {
        let goal = "Draft an email to Dana thanking her for lunch"
        let draft = [control("To:", "AXTextField"), control("Subject:", "AXTextField"), control("Message body", "AXTextArea")]
        guard case .type("Dana", let to) = try plan(goal, ["click New Message"], draft, app: "Mail").step
        else { Issue.record("not addressed"); return }
        #expect(to?.label == "To:")
        guard case .type("Dear all", let body) = try plan(goal, ["click New Message", "type \"Dana\" into To:"], draft, app: "Mail").step
        else { Issue.record("not written"); return }
        #expect(body?.label == "Message body")
        guard case .complete = try plan(goal, ["click New Message", "type \"Dana\" into To:", COMPOSED_STEP], draft, app: "Mail").step
        else { Issue.record("not finished"); return }
    }

    @Test("The app named with the text is opened first")
    func opensNamedApp() throws {
        let goal = "Write a poem about rain in TextEdit"
        guard case .open(let app) = try plan(goal, [], notes).step else { Issue.record("not opened"); return }
        #expect(app.name == "TextEdit")
        guard case .click(let new) = try plan(goal, ["open TextEdit"], [], app: "TextEdit", menus: ["New"]).step
        else { Issue.record("no click"); return }
        #expect(new.label == "New")
    }

    @Test("A second text gets its own new item")
    func twoTexts() throws {
        let goal = "Draft an email to Dana about lunch and draft an email to Dana and Tom about dinner"
        #expect(composeRequests(goal).map(\.text) == ["Draft an email to Dana about lunch", "draft an email to Dana and Tom about dinner"])
        let draft = [control("New Message"), control("To:", "AXTextField"), control("Message body", "AXTextArea")]
        let first = ["click New Message", "type \"Dana\" into To:", COMPOSED_STEP]
        guard case .click(let new) = try plan(goal, first, draft, app: "Mail").step else { Issue.record("no click"); return }
        #expect(new.label == "New Message")
        guard case .type("Dana and Tom", _) = try plan(goal, first + ["click New Message"], draft, app: "Mail").step
        else { Issue.record("not addressed"); return }
        let second = first + ["click New Message", "type \"Dana and Tom\" into To:"]
        guard case .type("Dear all", _) = try plan(goal, second, draft, app: "Mail").step else { Issue.record("not written"); return }
        guard case .complete = try plan(goal, second + [COMPOSED_STEP], draft, app: "Mail").step else { Issue.record("not finished"); return }
        // A mail does not go into the note made for the first text.
        guard case .open(let app) = try plan(
            "Draft a note about lunch and write an email to Tom about dinner", ["open Notes", "click New Note", COMPOSED_STEP], notes
        ).step else { Issue.record("no app"); return }
        #expect(app.name == "Mail")
    }

    @Test("Words given for one item and a text for another both arrive")
    func givenAndComposed() throws {
        let goal = "Create a new note that says milk and eggs and then draft an email to Dana about dinner"
        guard case .type("milk and eggs", _) = try plan(goal, ["click New Note"], notes, reply: "milk and eggs").step
        else { Issue.record("not typed"); return }
        guard case .open(let app) = try plan(goal, ["click New Note", "type \"milk and eggs\""], notes).step
        else { Issue.record("no app"); return }
        #expect(app.name == "Mail")
    }

    @Test("An old note opened after the new one is not written in")
    func leftForAnOldNote() throws {
        let goal = "Create a new note, open the grocery list and write a poem about rain"
        guard case .click(let new) = try plan(goal, ["click New Note", "click Grocery list"], notes).step
        else { Issue.record("no click"); return }
        #expect(new.label == "New Note")
    }

    @Test("Text that is not composed still has to be in the request")
    func givenWords() throws {
        let done = ["click New Note"]
        guard case .type("red shoes", _) = try plan("Write a new note that says red shoes", done, notes, reply: "Red shoes").step
        else { Issue.record("not typed"); return }
        if case .type = try plan("Write a new note that says red shoes", done, notes, reply: "Blue hats").step {
            Issue.record("typed words nobody said")
        }
    }

    @Test("The cascade starts a text with the control for it, not with typing the request")
    func firstStep() throws {
        var timings = Timings()
        let args = ActArgs(
            task: "Write a short thank you message to the team", treeFile: nil, image: nil, threshold: 0.5, noVision: true,
            shortlist: nil, model: URL(fileURLWithPath: "/nonexistent"), litertLib: nil, dispatchDir: nil
        )
        let decision = cascadeRules(
            args, elements: notes, frontApp: FrontAppInfo(name: "Notes", bundleId: nil), timings: &timings, totalStarted: .now()
        )
        #expect(decision?.element?.label == "New Note")
        #expect(decision?.isFirstPart == true)
    }

    @Test("A reply is made plain")
    func cleaned() {
        #expect(cleanComposed("Subject: Lunch\n\n**Hi** Dana,\n\nSee you.\n\nBest,\n[Your Name]") == "Hi Dana,\n\nSee you.\n\nBest,")
        #expect(cleanComposed("- Milk\n* Eggs\n3. Bread\tand butter") == "Milk\nEggs\nBread and butter")
        #expect(cleanComposed("\"See you soon.\"") == "See you soon.")
        #expect(cleanComposed("```\n[Text]\n```") == "")
        #expect(onOneLine("Milk\nEggs\nBread") == "Milk, Eggs, Bread")
        #expect(onOneLine("Hi all,\n\nSee you.") == "Hi all, See you.")
    }
}
