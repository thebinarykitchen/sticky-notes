import UITestSupport
import XCTest

final class CanvasTests: AppTestCase {
    /// An empty board has nothing for the overview to show, and without the model nothing to
    /// make notes with. A double tap on the canvas adds a note centred on the tap; the toolbar's
    /// button, the same verb for anyone a double tap doesn't suit, adds another.
    func testAnEmptyBoardTakesNotesFromADoubleTapAndTheToolbar() {
        let canvas = launch()

        step("An empty board: no overview, and without the model no Make Notes") {
            canvas.expectEmpty()
                .check {
                    XCTAssertFalse($0.overviewButton.isEnabled)
                    // Without Apple Intelligence, the toolbar is what it always was.
                    XCTAssertFalse($0.makeNotesButton.exists)
                }
        }
        step("A double tap adds a note centred on the tap") {
            let tap = canvas.point(0.5, 0.35)
            // Read before tapping: the coordinate is relative to the canvas, which the keyboard
            // shortens as soon as the new note takes focus.
            let tapped = tap.screenPoint
            tap.doubleTap()
            let note = canvas.notes.firstMatch.awaiting("the new note")
            XCTAssertEqual(canvas.notes.count, 1)
            // Written on in the middle until that ends.
            canvas.stopWriting()
            XCTAssertEqual(note.frame.midX, tapped.x, accuracy: 1, "the note at \(note.frame)")
            XCTAssertEqual(note.frame.midY, tapped.y, accuracy: 1, "the note at \(note.frame)")
            canvas.emptyState.awaitingDisappearance("the empty state")
        }
        step("The toolbar's button adds another") {
            canvas.add()
                .expectNotes(2)
        }
    }

    /// The seeded canvas passes the accessibility audit. A double tap on a note is not a double
    /// tap on the canvas. Written on, a note comes to the middle of what the keyboard leaves of
    /// the canvas, over the rest of the board, blurred; a tap on another note lands on the blur
    /// and ends the writing, which puts the note back where it was. A drag moves a note without
    /// counting as the tap it runs alongside. Its menu changes its color: menu items drop their
    /// identifiers, so the colors are matched by label, and picking one leaves the menu open, so
    /// it is closed and opened again to see the color kept. "Buy oat milk" dropped right on
    /// "Call the dentist before Friday" covers it, so a press there opens the dropped note's menu.
    func testNotesAreWrittenMovedColoredAndDroppedOnTop() throws {
        let canvas = launch(seeded: true)
        let note = canvas.note(saying: "Buy oat milk").awaiting("a seeded note")
        let other = canvas.note(saying: "Call the dentist before Friday").awaiting("another note")

        try step("The seeded canvas passes the audit; a double tap on a note adds none") {
            let before = canvas.notes.count
            try canvas.audit()
            note.doubleTap()
            XCTAssertEqual(canvas.notes.count, before)
            canvas.stopWriting()
        }
        let start = note.frame
        step("Written on, a note comes to the middle, and a tap on the blur puts it back") {
            let otherStart = other.frame
            note.tap()
            app.keyboards.firstMatch.awaiting("the keyboard")
            canvas.blur.awaiting("the blur")
            // Read now: the keyboard has shortened it — unless the simulator remembers a
            // hardware keyboard and shows none, which leaves this centring in the whole canvas.
            let frame = canvas.surface.frame
            XCTAssertEqual(note.frame.midX, frame.midX, accuracy: 1, "the note at \(note.frame)")
            XCTAssertEqual(note.frame.midY, frame.midY, accuracy: 1, "the note at \(note.frame)")
            // Its right edge, clear of the note in the middle.
            other.point(0.85, 0.5).tap()
            canvas.blur.awaitingDisappearance("the blur")
            app.keyboards.firstMatch.awaitingDisappearance("the keyboard")
            XCTAssertEqual(note.frame.midX, start.midX, accuracy: 1, "the note at \(note.frame)")
            XCTAssertEqual(note.frame.midY, start.midY, accuracy: 1, "the note at \(note.frame)")
            XCTAssertEqual(other.frame.midX, otherStart.midX, accuracy: 1, "the other note moved")
            XCTAssertEqual(other.frame.midY, otherStart.midY, accuracy: 1, "the other note moved")
        }
        step("A drag moves a note without starting to write") {
            canvas.drag(note, to: canvas.point(0.6, 0.75))
            XCTAssertGreaterThan(note.frame.midX - start.midX, 40, "the note didn't move right")
            XCTAssertGreaterThan(note.frame.midY - start.midY, 100, "the note didn't move down")
            XCTAssertFalse(
                app.keyboards.firstMatch.waitForExistence(timeout: 2), "a drag started writing")
        }
        step("Its menu changes its color, and the color is kept") {
            XCTAssertTrue(note.openMenu(showing: app.buttons["Yellow"], "the colors").isSelected)
            app.buttons["Pink"].tap()
            canvas.closeTheMenu()
            XCTAssertTrue(
                note.openMenu(showing: app.buttons["Pink"], "the colors again").isSelected)
            XCTAssertFalse(app.buttons["Yellow"].isSelected)
            canvas.closeTheMenu()
        }
        step("Dropped on another note, it covers it and takes the press") {
            let target = other.point(0.5, 0.5)
            canvas.drag(note, to: target)
            target.press(forDuration: 1.0)
            app.buttons["Delete"].awaiting("the Delete item").tap()
            note.awaitingDisappearance("the dropped note")
            XCTAssertTrue(other.exists)
        }
    }

    /// On the real store: typed text and a move both survive a relaunch. Cleans up after itself,
    /// so it is safe on a store that already holds notes.
    func testANoteSurvivesARelaunch() {
        let text = "Relaunch \(UUID().uuidString.prefix(8))"

        step("A note written on the real store") {
            launch(store: .onDisk)
                .addNote(saying: text)
        }
        let canvas = step("Left and relaunched, the note is still there") {
            // Into the background first, as anyone leaving does, which saves typing that hasn't
            // paused yet; then gone. Terminating straight away beats the save.
            XCUIDevice.shared.press(.home)
            XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10), "the app never left")
            app.terminate()
            return launch(store: .onDisk)
                .expectNote(text, "the note after relaunch")
        }
        step("Clean up the persistent store") {
            canvas.delete(canvas.note(saying: text))
        }
    }
}
