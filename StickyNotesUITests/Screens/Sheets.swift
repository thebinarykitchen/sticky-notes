import AccessibilityIdentifiers
import PurchaseUITesting
import UITestSupport
import XCTest

/// The sheet that shows every note on a board as a map.
@MainActor
struct Overview: Screen {
    let app: XCUIApplication

    var anchor: XCUIElement { notes.firstMatch }
    var name: String { "the overview" }

    var notes: XCUIElementQuery {
        app.descendants(matching: .any).matching(identifier: A11y.Overview.note)
    }

    func note(saying text: String) -> XCUIElement {
        notes.matching(NSPredicate(format: "label == %@", text)).firstMatch
    }

    /// The system's own Cancel, found by its label.
    @discardableResult
    func cancel() -> Canvas {
        app.navigationBars.buttons["Cancel"].tap()
        return leaving(to: Canvas(app: app))
    }

    /// Picks the note saying `text`, which brings it to the middle of the canvas. Not `tap()` on
    /// the element: it takes no touches itself, and the map under it does.
    @discardableResult
    func pick(_ text: String) -> Canvas {
        note(saying: text).point(0.5, 0.5).tap()
        return leaving(to: Canvas(app: app))
    }
}

/// Make Notes' sheet: text that Apple Intelligence makes notes of.
@MainActor
struct MakeNotes: Screen {
    let app: XCUIApplication

    var anchor: XCUIElement { field }
    var name: String { "the field notes are made from" }

    var field: XCUIElement { app.find(A11y.MakeNotes.text) }

    /// Writes `text` in the field, over whatever an earlier opening left there.
    @discardableResult
    func write(_ text: String) -> Self {
        if let left = field.value as? String, !left.isEmpty, left != text {
            app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: left.count))
        }
        app.typeText(text)
        return self
    }

    /// Lets the keyboard go as an audit takes it, and waits for the sheet to come down to its
    /// part height without it. An audit that takes the keyboard itself samples the sheet on the
    /// way down, and reads the title, blurred in passing, as text with no element.
    @discardableResult
    func puttingTheKeyboardAway() throws -> Self {
        // Every issue ignored: this audit runs for what it does to the keyboard, which one of a
        // single type, `.sufficientElementDescription`, left up.
        try app.performAccessibilityAudit { _ in true }
        app.keyboards.firstMatch.awaitingDisappearance("the keyboard")
        field.awaitingStillness()
        return self
    }

    /// Taps the field, which an audit takes the keyboard from.
    @discardableResult
    func focus() -> Self {
        field.tap()
        return self
    }

    /// The system's own Cancel, found by its label.
    @discardableResult
    func cancel() -> Canvas {
        app.buttons["Cancel"].tap()
        return leaving(to: Canvas(app: app))
    }

    /// Add Notes, which closes the sheet.
    @discardableResult
    func addNotes() -> Canvas {
        app.buttons[A11y.MakeNotes.addButton].tap()
        return leaving(to: Canvas(app: app))
    }

    /// Add Notes on the last free run, which offers Pro as the notes land.
    @discardableResult
    func addNotesExpectingPro() -> ProSheet<Canvas> {
        app.buttons[A11y.MakeNotes.addButton].tap()
        return ProSheet(app: app, presenter: Canvas(app: app))
            .awaiting()
            .expectReason("makeNotes")
            .expectColors()
    }
}

/// What this app's Pro sheet shows besides what every app's does: the colors Pro adds.
@MainActor
extension ProSheet {
    /// Fails unless the colors Pro adds are drawn: every sheet shows them, whatever brought it up.
    @discardableResult
    func expectColors(file: StaticString = #filePath, line: UInt = #line) -> Self {
        app.find(A11y.Pro.colorGallery).awaiting("the Pro colors", file: file, line: line)
        return self
    }
}
