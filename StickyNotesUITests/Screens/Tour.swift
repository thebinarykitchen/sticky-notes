import AccessibilityIdentifiers
import UITestSupport
import XCTest

/// The tour: a welcome page, then a page per gesture with a board of its own to practise it on.
/// Under Reduce Motion, as every UI test runs, each page's demonstration is a still.
@MainActor
struct Tour<Presenter: Screen>: Screen {
    let app: XCUIApplication
    /// Where the tour goes back to: the board on a first launch, or whatever put it back up.
    let presenter: Presenter

    var anchor: XCUIElement { app.find(A11y.Tour.view) }
    var name: String { "the tour" }

    var advanceButton: XCUIElement { app.buttons[A11y.Tour.advanceButton] }
    var instruction: XCUIElement { app.find(A11y.Tour.instruction) }
    var practiceBoard: XCUIElement { app.find(A11y.Tour.practiceBoard) }

    /// The practice board's notes, which carry the identifier every note does.
    var practiceNotes: XCUIElementQuery {
        practiceBoard.descendants(matching: .any).matching(identifier: A11y.Note.card)
    }

    /// The point over the practice board's bin, where the canvas puts it, at the bottom.
    var practiceBin: XCUICoordinate {
        let frame = practiceBoard.frame
        return practiceBoard.point(0, 0).withOffset(
            CGVector(dx: frame.width / 2, dy: frame.height - Trash.centerAboveBottom))
    }

    /// Whether the page says its gesture was done: its instruction has a value once it is.
    var isPractised: Bool { !((instruction.value as? String) ?? "").isEmpty }

    @discardableResult
    func expectPage(_ page: String) -> Self {
        app.find(A11y.Tour.page(page)).awaiting("the \(page) page")
        return self
    }

    /// Presses on to the page `page`, the way on never shut: not everyone can do every gesture,
    /// and the pages don't ask for one.
    @discardableResult
    func advance(to page: String, file: StaticString = #filePath, line: UInt = #line) -> Self {
        let advance = advanceButton.awaiting("the way on", file: file, line: line)
        XCTAssertTrue(
            advance.isEnabled, "The way off a page must never be shut", file: file, line: line)
        advance.tap()
        return expectPage(page)
    }

    /// Fails unless the lesson page `lesson` says what to do and has a note to practise on, not
    /// yet practised.
    @discardableResult
    func expectALesson(_ lesson: String, file: StaticString = #filePath, line: UInt = #line)
        -> Self
    {
        instruction.awaiting(
            "what the \(lesson) page asks the reader to do", file: file, line: line)
        practiceNotes.firstMatch.awaiting(
            "a note to practise on, on the \(lesson) page", file: file, line: line)
        XCTAssertFalse(
            isPractised, "Done before anything was done, on the \(lesson) page", file: file,
            line: line)
        return self
    }

    /// Waits for the page to say its gesture was done.
    @discardableResult
    func expectPractised(file: StaticString = #filePath, line: UInt = #line) -> Self {
        let said = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value != nil AND value != ''"), object: instruction)
        XCTAssertEqual(
            XCTWaiter.wait(for: [said], timeout: 10), .completed,
            "The page never said its gesture was done", file: file, line: line)
        return self
    }

    /// Waits for the practice board to hold `count` notes.
    @discardableResult
    func expectPracticeNotes(
        _ count: Int, _ what: String, file: StaticString = #filePath, line: UInt = #line
    ) -> Self {
        practiceNotes.awaiting(count: count, what, file: file, line: line)
        return self
    }

    /// The practice board's Undo, after a note went in its bin.
    @discardableResult
    func undo() -> Self {
        app.buttons[A11y.Canvas.undoButton].awaiting("Undo").tap()
        return self
    }

    /// Skips the rest of the tour, back to what put it up.
    @discardableResult
    func skip() -> Presenter {
        app.buttons[A11y.Tour.skipButton].awaiting("the way out").tap()
        awaitingDisappearance()
        return presenter.awaiting()
    }

    /// Presses on past the last page, back to what put it up.
    @discardableResult
    func finish() -> Presenter {
        advanceButton.awaiting("the way out").tap()
        awaitingDisappearance()
        return presenter.awaiting()
    }
}

extension Tour where Presenter == Canvas {
    /// The tour a first launch puts up over the board.
    init(app: XCUIApplication) {
        self.init(app: app, presenter: Canvas(app: app))
    }
}
