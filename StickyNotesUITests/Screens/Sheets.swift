import AccessibilityIdentifiers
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
        awaitingDisappearance()
        return Canvas(app: app)
    }

    /// Picks the note saying `text`, which brings it to the middle of the canvas. Not `tap()` on
    /// the element: it takes no touches itself, and the map under it does.
    @discardableResult
    func pick(_ text: String) -> Canvas {
        note(saying: text).point(0.5, 0.5).tap()
        awaitingDisappearance()
        return Canvas(app: app)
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
        awaitingDisappearance()
        return Canvas(app: app)
    }

    /// Add Notes, which closes the sheet.
    @discardableResult
    func addNotes() -> Canvas {
        app.buttons[A11y.MakeNotes.addButton].tap()
        awaitingDisappearance()
        return Canvas(app: app)
    }

    /// Add Notes on the last free run, which offers Pro as the notes land.
    @discardableResult
    func addNotesExpectingPro() -> ProSheet<Canvas> {
        app.buttons[A11y.MakeNotes.addButton].tap()
        return ProSheet(app: app, presenter: Canvas(app: app))
            .awaiting()
            .expectReason("makeNotes")
    }
}

/// The sheet that sells Pro. Every launch passes `--no-storekit`, so the price never loads and
/// it offers Try Again; buying itself is `PurchaseTests`', against `SKTestSession`.
///
/// Generic over the screen that brought it up, which ``close()`` returns to.
@MainActor
struct ProSheet<Presenter: Screen>: Screen {
    let app: XCUIApplication
    let presenter: Presenter

    var anchor: XCUIElement { app.find(A11y.Pro.sheet) }
    var name: String { "the Pro sheet" }

    /// Fails unless the sheet says it came up for `feature`, with the colors Pro adds drawn:
    /// every sheet shows them, whatever brought it up.
    @discardableResult
    func expectReason(
        _ feature: String, file: StaticString = #filePath, line: UInt = #line
    ) -> Self {
        app.find(A11y.Pro.reason(feature)).awaiting(
            "the reason \(feature)", file: file, line: line)
        app.find(A11y.Pro.colorGallery).awaiting(
            "the Pro colors, on the sheet for \(feature)", file: file, line: line)
        return self
    }

    /// Restore, which under `--no-storekit` finds nothing, as a store with nothing to restore
    /// would, and says so.
    @discardableResult
    func restore() -> Self {
        app.buttons[A11y.Pro.restoreButton].tap()
        app.find(A11y.Pro.message).awaiting("what the restore found")
        return self
    }

    /// The system's Cancel, in the navigation bar: outside the container `A11y.Pro.sheet` names,
    /// so found by its label.
    @discardableResult
    func close() -> Presenter {
        app.navigationBars.buttons["Cancel"].tap()
        awaitingDisappearance()
        return presenter
    }
}

@MainActor
extension Screen {
    /// Fails if the Pro sheet is up: what was just done should have been free.
    @discardableResult
    func expectNoProSheet(
        _ message: String, file: StaticString = #filePath, line: UInt = #line
    ) -> Self {
        XCTAssertFalse(app.find(A11y.Pro.sheet).exists, message, file: file, line: line)
        return self
    }
}
