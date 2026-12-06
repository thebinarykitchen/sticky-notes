import UITestSupport
import XCTest

/// The sheet that shows every note on a board, and going to one from it. On the sample "Home"
/// board.
final class OverviewTests: AppTestCase {
    /// The overview shows every note on the board and no other, and passes the accessibility
    /// audit. Opening it while a note is written on ends the writing, as a tap on the blur does.
    /// Closed, it leaves the canvas where it was; a note picked, scrolled off to one side, comes
    /// to the middle. That pick is where the board is left: another board opens at its own
    /// place, and the first reopens where it was.
    func testTheOverviewShowsPicksAndLeavesEachBoardWhereItWas() throws {
        let canvas = launch(seeded: true)
        let note = canvas.note(saying: "Buy oat milk").awaiting("a seeded note")

        try step("The overview shows every note on this board and no other, and passes the audit") {
            let onTheBoard = canvas.notes.count
            try canvas.openOverview()
                .check {
                    XCTAssertEqual($0.notes.count, onTheBoard)
                    $0.note(saying: "Buy oat milk").awaiting("a note on this board")
                    XCTAssertFalse(
                        $0.note(saying: "Book the team offsite").exists, "a note from Work")
                }
                .audit()
                .cancel()
        }
        step("Opening it while a note is written on ends the writing") {
            note.tap()
            canvas.blur.awaiting("the blur")
            canvas.openOverview()
                .check { _ in
                    XCTAssertFalse(canvas.blur.exists, "still writing behind the sheet")
                }
                .cancel()
        }
        step("Closed, it leaves the canvas where it was") {
            canvas.scroll()
            let before = note.frame
            canvas.openOverview()
                .cancel()
            XCTAssertEqual(note.frame.midX, before.midX, accuracy: 1, "the canvas moved")
            XCTAssertEqual(note.frame.midY, before.midY, accuracy: 1, "the canvas moved")
        }
        let left = step("A note picked comes to the middle") {
            let frame = canvas.surface.frame
            canvas.openOverview()
                .pick("Buy oat milk")
            XCTAssertEqual(note.frame.midX, frame.midX, accuracy: 1, "the note at \(note.frame)")
            XCTAssertEqual(note.frame.midY, frame.midY, accuracy: 1, "the note at \(note.frame)")
            return note.frame
        }
        step("Another board opens at its own place, and the first where it was left") {
            let work = canvas.openBoard("Work")
                .note(saying: "Book the team offsite")
                .awaiting("Work's note")
            // Where `SampleData` puts it, from a board opened at (0, 0).
            XCTAssertEqual(work.frame.midX - canvas.surface.frame.minX, 140, accuracy: 1)
            XCTAssertEqual(work.frame.midY - canvas.surface.frame.minY, 220, accuracy: 1)
            let back = canvas.openBoard("Home")
                .note(saying: "Buy oat milk")
                .awaiting("the note, back on its board")
            XCTAssertEqual(
                back.frame.midX, left.midX, accuracy: 1, "at \(back.frame), left \(left)")
            XCTAssertEqual(
                back.frame.midY, left.midY, accuracy: 1, "at \(back.frame), left \(left)")
        }
    }

    /// On the real store, whose board keeps its id across launches. The system keeps what a scene
    /// stored once the app has gone to the background. Cleans up after itself.
    func testABoardReopensWhereItWasLeftAfterARelaunch() {
        let text = "Place \(UUID().uuidString.prefix(8))"

        let left = step("A note, the canvas scrolled") {
            let canvas = launch(store: .onDisk)
                .addNote(saying: text)
                .stopWriting()
                .scroll()
            return canvas.note(saying: text).frame
        }
        let back = step("Left and relaunched, the note is back") {
            XCUIDevice.shared.press(.home)
            // Under a test runner it never reaches suspended. A moment for the scene to store its
            // state.
            let backgrounded = XCTNSPredicateExpectation(
                predicate: NSPredicate { _, _ in self.app.state != .runningForeground },
                object: nil)
            XCTAssertEqual(XCTWaiter().wait(for: [backgrounded], timeout: 15), .completed)
            Thread.sleep(forTimeInterval: 2)
            app.terminate()
            return launch(store: .onDisk)
                .note(saying: text)
                .awaiting("the note after a relaunch")
        }
        let frame = back.frame
        step("Clean up the persistent store") {
            back.point(0.5, 0.5).press(forDuration: 1.0)
            app.buttons["Delete"].awaiting("the Delete item").tap()
            back.awaitingDisappearance("the cleaned-up note")
        }
        step("The board reopened where it was left") {
            XCTAssertEqual(frame.midX, left.midX, accuracy: 1, "at \(frame), left \(left)")
            XCTAssertEqual(frame.midY, left.midY, accuracy: 1, "at \(frame), left \(left)")
        }
    }
}
