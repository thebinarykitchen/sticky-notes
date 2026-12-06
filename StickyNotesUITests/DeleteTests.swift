import UITestSupport
import XCTest

final class DeleteTests: AppTestCase {
    /// Every lesson known, as every other test launches: no hint over the notes. A drop short
    /// of the bin is a move; onto it, a delete that Undo brings back, the offer going once used.
    /// Deleting from the menu offers Undo too; left alone, the offer goes by itself and the note
    /// stays deleted.
    func testTheBinAndTheMenuDeleteAndUndoBringsBack() {
        let canvas = launch(seeded: true)
        let note = canvas.note(saying: "Buy oat milk").awaiting("a seeded note")
        let before = canvas.notes.count

        step("No hint, and a drop short of the bin is a move") {
            XCTAssertFalse(canvas.lessonHint.exists, "a hint for a known gesture")
            canvas.drag(note, to: canvas.point(0.5, 0.5))
            XCTAssertTrue(note.exists)
            XCTAssertFalse(canvas.undoButton.exists)
        }
        step("Onto the bin, a delete that Undo brings back") {
            canvas.bin(note)
                .check { XCTAssertEqual($0.notes.count, before - 1) }
                .undo()
                .expectNote("Buy oat milk", "the note brought back")
                .check {
                    XCTAssertEqual($0.notes.count, before)
                    $0.undoButton.awaitingDisappearance("Undo, once used")
                }
        }
        step("The menu deletes, and Undo brings it back") {
            canvas.delete(note)
                .undo()
                .expectNote("Buy oat milk", "the note brought back")
        }
        step("Left alone, the offer goes and the note stays deleted") {
            canvas.choose("Delete", fromTheMenuOf: note)
                .check {
                    $0.undoButton.awaiting("Undo")
                    $0.undoButton.awaitingDisappearance("Undo, after a while", timeout: 10)
                    XCTAssertFalse($0.note(saying: "Buy oat milk").exists)
                }
        }
    }

    func testPinchingANoteUntilItCrumplesDeletesItAndUndoBringsItBack() {
        let canvas = launch()

        let note = step("A note of its own, back in its place, out from under the blur") {
            canvas.addNote(saying: "Crumple me")
                .stopWriting()
                .note(saying: "Crumple me")
        }
        step("Pinched until it crumples, it is deleted, and Undo brings it back") {
            note.pinch(withScale: 0.1, velocity: -3)
            note.awaitingDisappearance("the crumpled note")
            canvas.undo()
                .expectNote("Crumple me", "the note brought back")
        }
    }
}
