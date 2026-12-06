import UITestSupport
import XCTest

/// Searching the sample boards from the list of boards: "Home", which a launch opens, and
/// "Work".
final class SearchTests: AppTestCase {
    /// Search finds notes case aside, and on every board: "Call the dentist before Friday" and
    /// "Ideas for the weekend" on Home, "Book the team offsite" on Work. Picking one from Home
    /// that is on Work opens Work with the note in the middle of the canvas.
    func testSearchFindsNotesOnEveryBoardAndAPickOpensItsBoard() {
        let boards = launch(seeded: true).showBoards()

        step("Search finds notes case aside, on every board") {
            boards.search(for: "THE")
                .expectResults(3)
        }
        step("A pick on another board opens it, the note in the middle") {
            let canvas = boards.searchTyping(
                String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3) + "offsite"
            )
            .expectResults(1)
            .pickTheFirstResult()
            let note = canvas.note(saying: "Book the team offsite").awaiting(
                "the note on its board")
            app.navigationBars["Work"].awaiting("the board it is on")
            let frame = canvas.surface.frame
            XCTAssertEqual(note.frame.midX, frame.midX, accuracy: 1, "the note at \(note.frame)")
            XCTAssertEqual(note.frame.midY, frame.midY, accuracy: 1, "the note at \(note.frame)")
        }
    }
}
