import AccessibilityIdentifiers
import PurchaseUITesting
import UITestSupport
import XCTest

/// A board's canvas: its notes, the toolbar's add, Make Notes and overview, the bin a dragged
/// note can go in, and Undo after a delete. The board behind it scrolls.
@MainActor
struct Canvas: Screen {
    let app: XCUIApplication

    var anchor: XCUIElement { surface }
    var name: String { "the canvas" }

    /// The canvas as it is on screen.
    var surface: XCUIElement { app.find(A11y.Canvas.surface) }
    var emptyState: XCUIElement { app.find(A11y.Canvas.emptyState) }
    var addButton: XCUIElement { app.buttons[A11y.Canvas.addButton] }
    var overviewButton: XCUIElement { app.buttons[A11y.Canvas.overviewButton] }
    var makeNotesButton: XCUIElement { app.buttons[A11y.Canvas.makeNotesButton] }
    var tourButton: XCUIElement { app.buttons[A11y.Canvas.tourButton] }
    var blur: XCUIElement { app.find(A11y.Canvas.blur) }
    var lessonHint: XCUIElement { app.find(A11y.Canvas.lessonHint) }
    /// The banner's Undo, shown for a few seconds after a delete.
    var undoButton: XCUIElement { app.buttons[A11y.Canvas.undoButton] }

    /// Every note on the canvas — see ``A11y/Note/card``.
    var notes: XCUIElementQuery {
        app.descendants(matching: .any).matching(identifier: A11y.Note.card)
    }

    /// The note whose text is exactly `text`.
    func note(saying text: String) -> XCUIElement {
        notes.containing(NSPredicate(format: "value == %@", text)).firstMatch
    }

    /// The point at a fraction of the canvas.
    func point(_ dx: CGFloat, _ dy: CGFloat) -> XCUICoordinate { surface.point(dx, dy) }

    /// The point over the bin, which is only drawn while a note is dragged.
    var trash: XCUICoordinate {
        let frame = surface.frame
        return point(0, 0).withOffset(
            CGVector(dx: frame.width / 2, dy: frame.height - Trash.centerAboveBottom))
    }

    /// The drag ``scroll()`` makes over the empty canvas: up and to the left, below the lowest
    /// seeded note.
    var scrollDrag: (from: XCUICoordinate, to: XCUICoordinate) {
        (point(0.85, 0.95), point(0.35, 0.6))
    }

    // MARK: Waiting

    @discardableResult
    func expectEmpty(_ what: String = "the empty state") -> Self {
        emptyState.awaiting(what)
        return self
    }

    @discardableResult
    func expectNote(_ text: String, _ what: String) -> Self {
        note(saying: text).awaiting(what)
        return self
    }

    /// Waits for `count` notes on the canvas.
    @discardableResult
    func expectNotes(_ count: Int, file: StaticString = #filePath, line: UInt = #line) -> Self {
        notes.awaiting(count: count, "notes", file: file, line: line)
        return self
    }

    // MARK: Writing

    /// The toolbar's add, which writes on the new note in the middle.
    @discardableResult
    func add() -> Self {
        addButton.awaiting("the add button").tap()
        return self
    }

    /// Adds a note with the toolbar's button and writes `text` on it.
    @discardableResult
    func addNote(saying text: String) -> Self {
        add()
            .write(text)
            .expectNote(text, "the typed note")
    }

    /// Types `text` on the note being written on.
    @discardableResult
    func write(_ text: String) -> Self {
        app.typeText(text)
        return self
    }

    /// Ends the writing on a note, which puts it back in its place: a tap on the blur over the
    /// board, in a corner the note in the middle never reaches.
    @discardableResult
    func stopWriting() -> Self {
        point(0, 0).withOffset(CGVector(dx: 8, dy: 8)).tap()
        blur.awaitingDisappearance("the blur")
        return self
    }

    // MARK: Gestures

    /// Drags the note `note` by its middle to `target`, and holds it there `hold` seconds.
    @discardableResult
    func drag(_ note: XCUIElement, to target: XCUICoordinate, holding hold: TimeInterval = 0.1)
        -> Self
    {
        note.point(0.5, 0.5).press(
            forDuration: 0.2, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: hold)
        return self
    }

    /// Drags `note` onto the bin.
    @discardableResult
    func bin(_ note: XCUIElement) -> Self {
        drag(note, to: trash, holding: 0.3)
        note.awaitingDisappearance("the binned note")
        return self
    }

    /// Drags the empty canvas by ``scrollDrag``, and lets go still, so it doesn't fling.
    @discardableResult
    func scroll() -> Self {
        let (from, to) = scrollDrag
        from.press(forDuration: 0.1, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.2)
        return self
    }

    // MARK: A note's menu

    /// Picks `item` from `note`'s menu. Menu items drop their identifiers; matched by label.
    @discardableResult
    func choose(_ item: String, fromTheMenuOf note: XCUIElement) -> Self {
        note.openMenu(showing: app.buttons[item], "\(item) in the menu").tap()
        return self
    }

    /// Deletes `note` from its menu.
    @discardableResult
    func delete(_ note: XCUIElement) -> Self {
        choose("Delete", fromTheMenuOf: note)
        note.awaitingDisappearance("the deleted note")
        return self
    }

    /// Picks a color only Pro has, which offers Pro rather than painting the note.
    @discardableResult
    func chooseExpectingPro(_ color: String, fromTheMenuOf note: XCUIElement) -> ProSheet<Canvas> {
        choose(color, fromTheMenuOf: note)
        return ProSheet(app: app, presenter: self)
            .awaiting()
            .expectReason("colors")
            .expectColors()
    }

    /// Closes a note's menu, which picking a color leaves open, with a tap at the top of the
    /// canvas.
    @discardableResult
    func closeTheMenu() -> Self {
        point(0.5, 0.05).tap()
        app.buttons["Delete"].awaitingDisappearance("the menu")
        return self
    }

    // MARK: Undo

    @discardableResult
    func undo() -> Self {
        undoButton.awaiting("Undo").tap()
        return self
    }

    // MARK: Elsewhere

    @discardableResult
    func openOverview() -> Overview {
        overviewButton.awaiting("Show All Notes").tap()
        return Overview(app: app).awaiting()
    }

    @discardableResult
    func openMakeNotes() -> MakeNotes {
        makeNotesButton.awaiting("Make Notes").tap()
        return MakeNotes(app: app).awaiting()
    }

    /// Make Notes, spent, still drawn, which offers Pro rather than its sheet.
    @discardableResult
    func openMakeNotesExpectingPro(file: StaticString = #filePath, line: UInt = #line)
        -> ProSheet<Canvas>
    {
        makeNotesButton.awaiting("Make Notes").tap()
        let sheet = ProSheet(app: app, presenter: self)
            .awaiting()
            .expectReason("makeNotes")
            .expectColors()
        XCTAssertFalse(MakeNotes(app: app).isShowing, "the sheet came up", file: file, line: line)
        return sheet
    }

    /// Show Me How, on the empty board, which puts the tour back up.
    @discardableResult
    func openTour() -> Tour<Canvas> {
        tourButton.awaiting("Show Me How, on the empty board").tap()
        return Tour(app: app, presenter: self).awaiting()
    }

    /// Goes back to the list of boards, on an iPhone; on an iPad the list is already beside the
    /// canvas. The back button is UIKit's, labeled with the list's title.
    @discardableResult
    func showBoards() -> Boards {
        let boards = Boards(app: app)
        if !boards.anchor.isPresentAndHittable {
            app.navigationBars.buttons["Boards"].awaiting("the back button").tap()
        }
        return boards.awaiting()
    }

    /// Opens the board named `name` from the list of boards.
    @discardableResult
    func openBoard(_ name: String) -> Canvas {
        showBoards()
            .open(name)
    }
}

/// The bin's place, mirrored from `TrashZone`, which this bundle can't import: its centre is this
/// far above the bottom of the canvas, in the middle.
enum Trash {
    static let centerAboveBottom: CGFloat = 40 + 64 / 2
}

@MainActor
extension XCUIElement {
    /// The point at a fraction of this element.
    func point(_ dx: CGFloat, _ dy: CGFloat) -> XCUICoordinate {
        coordinate(withNormalizedOffset: CGVector(dx: dx, dy: dy))
    }
}
