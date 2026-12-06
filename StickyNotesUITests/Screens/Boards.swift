import AccessibilityIdentifiers
import PurchaseUITesting
import UITestSupport
import XCTest

/// The list of boards: a phone's first screen back from the canvas, an iPad's sidebar. Search,
/// New Board, Pro's row and About are on it.
@MainActor
struct Boards: Screen {
    let app: XCUIApplication

    var anchor: XCUIElement { addButton }
    var name: String { "the list of boards" }

    /// `+`, which is only on screen while the list is.
    var addButton: XCUIElement { app.buttons[A11y.Boards.addButton] }
    var proRow: XCUIElement { app.find(A11y.Pro.listRow) }
    var restoreButton: XCUIElement { app.buttons[A11y.Pro.listRestoreButton] }
    var searchField: XCUIElement { app.searchFields.firstMatch }
    var results: XCUIElementQuery { app.buttons.matching(identifier: A11y.Boards.searchResult) }

    /// The row of the board named `name` in the list of boards, and not the open board's title,
    /// which on an iPad reads the same.
    func row(_ name: String) -> XCUIElement {
        app.staticTexts.matching(identifier: A11y.Boards.row)
            .matching(NSPredicate(format: "label == %@", name)).firstMatch
    }

    @discardableResult
    func open(_ name: String) -> Canvas {
        row(name).awaiting("the board \(name)").tap()
        return Canvas(app: app).awaiting()
    }

    /// Names a board in the prompt `+` opens, and waits for its empty canvas.
    @discardableResult
    func addBoard(_ name: String) -> Canvas {
        addButton.tap()
        app.alerts.textFields.firstMatch.awaiting("the name field").typeText(name)
        app.alerts.buttons["Create"].tap()
        return Canvas(app: app)
            .awaiting()
            .expectEmpty("the new board \(name)'s empty canvas")
    }

    /// `+` past the free boards, never drawn dead, which offers Pro rather than the prompt.
    @discardableResult
    func addBoardExpectingPro(file: StaticString = #filePath, line: UInt = #line)
        -> ProSheet<Boards>
    {
        XCTAssertTrue(addButton.isEnabled, "New Board drawn dead", file: file, line: line)
        addButton.tap()
        let sheet = ProSheet(app: app, presenter: self)
            .awaiting()
            .expectReason("boards")
            .expectColors()
        XCTAssertFalse(
            app.alerts.firstMatch.exists, "the name prompt came up behind the sheet",
            file: file, line: line)
        return sheet
    }

    /// Deletes the board `name` from its menu, through the confirmation.
    @discardableResult
    func delete(_ name: String) -> Self {
        row(name).awaiting("the \(name) board")
            .openMenu(showing: app.buttons["Delete"], "the Delete item").tap()
        app.buttons["Delete Board"].awaiting("the confirmation").tap()
        row(name).awaitingDisappearance("the deleted board")
        return self
    }

    /// Fails unless the board `name`'s Delete is shut: the last board can't be deleted.
    @discardableResult
    func expectUndeletable(_ name: String, file: StaticString = #filePath, line: UInt = #line)
        -> Self
    {
        let delete = row(name).awaiting("the \(name) board")
            .openMenu(showing: app.buttons["Delete"], "the Delete item")
        XCTAssertFalse(delete.isEnabled, "the last board deleted", file: file, line: line)
        return self
    }

    /// Searches every board's notes for `text`. The search field is UIKit's, found by type.
    @discardableResult
    func search(for text: String) -> Self {
        let field = searchField.awaiting("the search field")
        field.tap()
        field.typeText(text)
        return self
    }

    /// Types onto the end of the search: `XCUIKeyboardKey.delete`s take letters off.
    @discardableResult
    func searchTyping(_ text: String) -> Self {
        searchField.typeText(text)
        return self
    }

    /// Waits for `count` notes found.
    @discardableResult
    func expectResults(_ count: Int, file: StaticString = #filePath, line: UInt = #line) -> Self {
        results.firstMatch.awaiting("the notes found", file: file, line: line)
        results.awaiting(count: count, "notes found", file: file, line: line)
        return self
    }

    /// Picks the first note found, which opens its board.
    @discardableResult
    func pickTheFirstResult() -> Canvas {
        results.firstMatch.tap()
        return Canvas(app: app).awaiting()
    }

    /// Pro's row, which sells it.
    @discardableResult
    func openPro() -> ProSheet<Boards> {
        proRow.awaiting("Pro's row").tap()
        return ProSheet(app: app, presenter: self)
            .awaiting()
            .expectReason(A11y.Pro.listReason)
            .expectColors()
    }

    /// The list's tour button, which puts the tour back up.
    @discardableResult
    func openTour() -> Tour<Boards> {
        app.buttons[A11y.Boards.tourButton].awaiting("the tour button").tap()
        return Tour(app: app, presenter: self).awaiting()
    }

    /// About, at the list's foot: scrolled until the privacy policy is there.
    @discardableResult
    func revealAbout() -> Self {
        reveal(
            app.find(A11y.About.privacyLink), "the privacy policy",
            swiping: app.collectionViews.firstMatch, attempts: 4)
    }
}
