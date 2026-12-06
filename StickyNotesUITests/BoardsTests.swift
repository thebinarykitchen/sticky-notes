import UITestSupport
import XCTest

/// Uses the sample boards: "Home", with "Buy oat milk" and three other notes, then "Work", with
/// "Book the team offsite".
final class BoardsTests: AppTestCase {
    /// A launch opens onto the first board, and each board shows only its own notes. A new
    /// board opens empty and keeps its own. Deleting a board asks first, and the last one
    /// can't be deleted.
    func testBoardsKeepTheirOwnNotesAndTheLastCantBeDeleted() {
        let canvas = launch(seeded: true)

        step("Each board shows only its own notes") {
            canvas.expectNote("Buy oat milk", "a Home note")
                .check { XCTAssertFalse($0.note(saying: "Book the team offsite").exists) }
                .openBoard("Work")
                .expectNote("Book the team offsite", "the Work note")
                .check { XCTAssertEqual($0.notes.count, 1) }
                .openBoard("Home")
                .expectNote("Buy oat milk", "a Home note, back again")
                .check { XCTAssertEqual($0.notes.count, 4) }
        }
        step("A new board opens empty and keeps its own") {
            canvas.showBoards()
                .addBoard("Groceries")
                .add()
                .check {
                    $0.notes.firstMatch.awaiting("the new note")
                    XCTAssertEqual($0.notes.count, 1)
                }
                .openBoard("Home")
                .expectNote("Buy oat milk", "a Home note")
                .check { XCTAssertEqual($0.notes.count, 4) }
        }
        step("Deleting a board asks first, and the last can't be deleted") {
            canvas.showBoards()
                .delete("Work")
                .delete("Groceries")
                .expectUndeletable("Home")
        }
    }
}
