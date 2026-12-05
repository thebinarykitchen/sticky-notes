import AccessibilityIdentifiers
import UITestSupport
import XCTest

/// Uses the sample boards: "Home", with "Buy oat milk" and three other notes, then "Work", with
/// "Book the team offsite".
final class BoardsTests: AppTestCase {
    /// A launch opens onto the first board, and each board shows only its own notes. A new
    /// board opens empty and keeps its own. Deleting a board asks first, and the last one
    /// can't be deleted.
    func testBoardsKeepTheirOwnNotesAndTheLastCantBeDeleted() {
        launch(seeded: true)
        app.note(saying: "Buy oat milk").awaiting("a Home note")
        XCTAssertFalse(app.note(saying: "Book the team offsite").exists)
        app.openBoard("Work")
        app.note(saying: "Book the team offsite").awaiting("the Work note")
        XCTAssertEqual(app.notes.count, 1)
        app.openBoard("Home")
        app.note(saying: "Buy oat milk").awaiting("a Home note, back again")
        XCTAssertEqual(app.notes.count, 4)

        app.showBoards()
        app.addBoardButton.tap()
        app.alerts.textFields.firstMatch.awaiting("the name field").typeText("Groceries")
        app.alerts.buttons["Create"].tap()
        app.find(A11y.Canvas.emptyState).awaiting("the new board's empty canvas")
        app.buttons[A11y.Canvas.addButton].tap()
        app.notes.firstMatch.awaiting("the new note")
        XCTAssertEqual(app.notes.count, 1)
        app.openBoard("Home")
        app.note(saying: "Buy oat milk").awaiting("a Home note")
        XCTAssertEqual(app.notes.count, 4)

        app.showBoards()
        for board in ["Work", "Groceries"] {
            app.boardRow(board).awaiting("the \(board) board")
                .openMenu(showing: app.buttons["Delete"], "the Delete item").tap()
            app.buttons["Delete Board"].awaiting("the confirmation").tap()
            app.boardRow(board).awaitingDisappearance("the deleted board")
        }
        XCTAssertFalse(
            app.boardRow("Home").openMenu(showing: app.buttons["Delete"], "the Delete item")
                .isEnabled)
    }
}
