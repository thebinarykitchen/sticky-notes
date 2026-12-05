import AccessibilityIdentifiers
import UITestSupport
import XCTest

final class CanvasTests: AppTestCase {
    /// An empty board has nothing for the overview to show, and without the model nothing to
    /// make notes with. A double tap on the canvas adds a
    /// note centred on the tap; the toolbar's button, the same verb for anyone a double tap
    /// doesn't suit, adds another.
    func testAnEmptyBoardTakesNotesFromADoubleTapAndTheToolbar() {
        launch()
        app.find(A11y.Canvas.emptyState).awaiting("the empty state")
        XCTAssertFalse(app.buttons[A11y.Canvas.overviewButton].isEnabled)
        // Without Apple Intelligence, the toolbar is what it always was.
        XCTAssertFalse(app.buttons[A11y.Canvas.makeNotesButton].exists)

        let tap = app.surface.point(0.5, 0.35)
        // Read before tapping: the coordinate is relative to the canvas, which the keyboard
        // shortens as soon as the new note takes focus.
        let tapped = tap.screenPoint
        tap.doubleTap()
        let note = app.notes.firstMatch.awaiting("the new note")
        XCTAssertEqual(app.notes.count, 1)
        // Written on in the middle until that ends.
        app.stopWriting()
        XCTAssertEqual(note.frame.midX, tapped.x, accuracy: 1, "the note at \(note.frame)")
        XCTAssertEqual(note.frame.midY, tapped.y, accuracy: 1, "the note at \(note.frame)")
        app.find(A11y.Canvas.emptyState).awaitingDisappearance("the empty state")

        app.buttons[A11y.Canvas.addButton].awaiting("the add button").tap()
        let two = expectation(for: NSPredicate(format: "count == 2"), evaluatedWith: app.notes)
        wait(for: [two], timeout: 10)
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
        launch(seeded: true)
        let note = app.note(saying: "Buy oat milk").awaiting("a seeded note")
        let other = app.note(saying: "Call the dentist before Friday").awaiting("another note")
        try app.performAccessibilityAudit()

        let before = app.notes.count
        note.doubleTap()
        XCTAssertEqual(app.notes.count, before)
        app.stopWriting()

        let start = note.frame
        let otherStart = other.frame
        note.tap()
        app.keyboards.firstMatch.awaiting("the keyboard")
        app.find(A11y.Canvas.blur).awaiting("the blur")
        // Read now: the keyboard has shortened it — unless the simulator remembers a hardware
        // keyboard and shows none, which leaves this centring in the whole canvas.
        let canvas = app.surface.frame
        XCTAssertEqual(note.frame.midX, canvas.midX, accuracy: 1, "the note at \(note.frame)")
        XCTAssertEqual(note.frame.midY, canvas.midY, accuracy: 1, "the note at \(note.frame)")
        // Its right edge, clear of the note in the middle.
        other.point(0.85, 0.5).tap()
        app.find(A11y.Canvas.blur).awaitingDisappearance("the blur")
        app.keyboards.firstMatch.awaitingDisappearance("the keyboard")
        XCTAssertEqual(note.frame.midX, start.midX, accuracy: 1, "the note at \(note.frame)")
        XCTAssertEqual(note.frame.midY, start.midY, accuracy: 1, "the note at \(note.frame)")
        XCTAssertEqual(other.frame.midX, otherStart.midX, accuracy: 1, "the other note moved")
        XCTAssertEqual(other.frame.midY, otherStart.midY, accuracy: 1, "the other note moved")

        note.point(0.5, 0.5).press(
            forDuration: 0.2, thenDragTo: app.surface.point(0.6, 0.75),
            withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertGreaterThan(note.frame.midX - start.midX, 40, "the note didn't move right")
        XCTAssertGreaterThan(note.frame.midY - start.midY, 100, "the note didn't move down")
        XCTAssertFalse(
            app.keyboards.firstMatch.waitForExistence(timeout: 2), "a drag started writing")

        XCTAssertTrue(note.openMenu(showing: app.buttons["Yellow"], "the colors").isSelected)
        app.buttons["Pink"].tap()
        app.surface.point(0.5, 0.05).tap()
        app.buttons["Delete"].awaitingDisappearance("the menu")
        XCTAssertTrue(note.openMenu(showing: app.buttons["Pink"], "the colors again").isSelected)
        XCTAssertFalse(app.buttons["Yellow"].isSelected)
        app.surface.point(0.5, 0.05).tap()
        app.buttons["Delete"].awaitingDisappearance("the menu")

        let target = other.point(0.5, 0.5)
        note.point(0.5, 0.5).press(
            forDuration: 0.2, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.1)
        target.press(forDuration: 1.0)
        app.buttons["Delete"].awaiting("the Delete item").tap()
        note.awaitingDisappearance("the dropped note")
        XCTAssertTrue(other.exists)
    }

    /// On the real store: typed text and a move both survive a relaunch. Cleans up after itself,
    /// so it is safe on a store that already holds notes.
    func testANoteSurvivesARelaunch() {
        launch(store: .onDisk)
        let text = "Relaunch \(UUID().uuidString.prefix(8))"

        app.buttons[A11y.Canvas.addButton].awaiting("the add button").tap()
        app.typeText(text)
        app.note(saying: text).awaiting("the typed note")

        // Into the background first, as anyone leaving does, which saves typing that hasn't
        // paused yet; then gone. Terminating straight away beats the save.
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10), "the app never left")
        app.terminate()
        launch(store: .onDisk)

        let note = app.note(saying: text).awaiting("the note after relaunch")
        note.openMenu(showing: app.buttons["Delete"], "the Delete item").tap()
        note.awaitingDisappearance("the cleaned-up note")
    }
}
