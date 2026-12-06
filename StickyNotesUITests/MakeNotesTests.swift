import UITestSupport
import XCTest

/// Making notes with Apple Intelligence, through the stand-in that makes a note of each line or
/// comma-separated item: the model's own notes vary, and it runs only where the host Mac has
/// it. `NoteWriterModelTests` checks what the model writes.
final class MakeNotesTests: AppTestCase {
    // Without the model, the toolbar being what it always was is `CanvasTests`'.

    /// The canvas with Make Notes, and the sheet empty and written in — Add Notes disabled,
    /// then enabled — pass the accessibility audit. Cancel, the system's own found by its
    /// label, adds nothing. A list becomes a note for each item, together in the middle of the
    /// canvas, in reading order: two to a row on an iPhone.
    func testMakeNotesCancelsOrMakesANoteForEachItem() throws {
        let canvas = launch(intelligence: .fake)

        try step("The canvas, and the sheet empty and written in, pass the audit") {
            canvas.makeNotesButton.awaiting("Make Notes")
            try canvas.audit()
                .openMakeNotes()
                .puttingTheKeyboardAway()
                .audit()
                // The audit takes the keyboard away.
                .focus()
                .write("Milk")
                .puttingTheKeyboardAway()
                .audit()
        }
        step("Cancel adds nothing") {
            MakeNotes(app: app).cancel()
                .expectEmpty("the empty canvas")
                .check { XCTAssertEqual($0.notes.count, 0) }
        }
        step("A list becomes a note for each item, together in the middle, in reading order") {
            canvas.openMakeNotes()
                .write("Milk, Eggs, Bread")
                .addNotes()
                .check {
                    let milk = $0.note(saying: "Milk").awaiting("the first note")
                    let eggs = $0.note(saying: "Eggs").awaiting("the second note")
                    let bread = $0.note(saying: "Bread").awaiting("the third note")
                    XCTAssertEqual($0.notes.count, 3)
                    XCTAssertEqual(milk.frame.midY, eggs.frame.midY, accuracy: 1)
                    XCTAssertLessThan(milk.frame.maxX, eggs.frame.minX)
                    XCTAssertEqual(bread.frame.midX, milk.frame.midX, accuracy: 1)
                    XCTAssertLessThan(milk.frame.maxY, bread.frame.minY)
                    let frame = $0.surface.frame
                    XCTAssertEqual((milk.frame.minX + eggs.frame.maxX) / 2, frame.midX, accuracy: 1)
                    XCTAssertEqual(
                        (milk.frame.minY + bread.frame.maxY) / 2, frame.midY, accuracy: 1)
                }
        }
    }
}
