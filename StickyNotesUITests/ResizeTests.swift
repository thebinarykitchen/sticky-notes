import UITestSupport
import XCTest

/// The note's side limits, mirrored from `NoteGeometry`, which this bundle can't import. Change
/// one there and the test here fails loudly rather than quietly proving nothing.
private enum Side {
    static let start: CGFloat = 160
    static let min: CGFloat = 100
    static let max: CGFloat = 320
    static let step: CGFloat = 40
}

/// On a note of its own: a pinch-in starts its fingers at the note's edges, and a seeded
/// neighbour overlapping one edge would take that finger.
final class ResizeTests: AppTestCase {
    private var note: XCUIElement { canvas.notes.firstMatch }

    override func setUp() async throws {
        try await super.setUp()
        launch()
            .add()
            .check { $0.notes.firstMatch.awaiting("the new note") }
            // A new note is written on in the middle, over a blur that takes every touch.
            .stopWriting()
        XCTAssertEqual(note.frame.width, Side.start, accuracy: 1)
    }

    /// The menu resizes a note one step at a time, the same verb for anyone a pinch doesn't
    /// suit; menu items drop their identifiers, so they're matched by label. Pinched in to a side
    /// between the crumple and the minimum, a note is held at the minimum, not deleted; pinched
    /// out, it grows, up to the maximum, and stays square.
    func testTheMenuAndAPinchResizeANoteWithinItsLimits() {
        step("The menu resizes a step at a time") {
            canvas.choose("Make Bigger", fromTheMenuOf: note)
            XCTAssertEqual(note.frame.width, Side.start + Side.step, accuracy: 1)
            canvas.choose("Make Smaller", fromTheMenuOf: note)
            XCTAssertEqual(note.frame.width, Side.start, accuracy: 1)
        }
        step("Pinched in short of a crumple, it is held at the minimum") {
            note.pinch(withScale: 0.55, velocity: -1)
            XCTAssertEqual(note.frame.width, Side.min, accuracy: 1)
        }
        step("Pinched out, it grows, up to the maximum, and stays square") {
            note.pinch(withScale: 1.4, velocity: 1)
            XCTAssertGreaterThan(note.frame.width, Side.min + 20, "the note didn't grow")
            note.pinch(withScale: 6, velocity: 3)
            XCTAssertEqual(note.frame.width, Side.max, accuracy: 1)
            XCTAssertEqual(note.frame.height, Side.max, accuracy: 1, "a note stays square")
        }
    }
}
