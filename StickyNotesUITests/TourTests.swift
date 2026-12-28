import AccessibilityIdentifiers
import UITestSupport
import XCTest

/// The tour: up on a first launch, a page per gesture with a board to practise it on, and back
/// whenever it is asked for. Under Reduce Motion, as every UI test runs, each page's
/// demonstration is a still: a loop would never let the app go idle.
final class TourTests: AppTestCase {
    private func launchTheTour() -> Tour<Canvas> {
        app = .underTest(tour: .due)
        app.launch()
        return Tour(app: app)
            .awaiting()
            .expectPage(A11y.Tour.welcomePage)
    }

    /// Up on a first launch. Pressing on walks through every page to the board, the way on
    /// never shut: not everyone can do every gesture, and the pages don't ask for one. Every page
    /// passes the accessibility audit, each with words and a board of its own. Each practice
    /// board runs the canvas's own gesture on notes of its own, and the page knows it was done:
    /// a double tap adds a note, a pinch resizes one, the bin deletes one that Undo brings back,
    /// and a pinch until it crumples deletes one. The reader's board is as it was.
    func testTheTourWalksThroughEveryPageAndItsPractice() throws {
        let tour = try step("Up on a first launch, passing the audit") {
            try launchTheTour()
                .audit()
        }
        for lesson in A11y.Tour.lessonPages {
            try step("The \(lesson) page, and its practice") {
                try tour.advance(to: lesson)
                    .expectALesson(lesson)
                    .audit()
                practise(lesson, on: tour)
            }
        }
        step("Pressed on to the board, which practice never reached") {
            tour.finish()
                .check {
                    XCTAssertFalse(Tour(app: app).isShowing)
                    XCTAssertEqual($0.notes.count, 0, "Practice reached the reader's board")
                }
        }
    }

    /// Does the gesture `lesson` teaches on its practice board, and waits for the page to say so.
    private func practise(_ lesson: String, on tour: Tour<Canvas>) {
        let before = tour.practiceNotes.count
        let note = tour.practiceNotes.firstMatch
        switch lesson {
        case "doubleTapToAdd":
            // Low on the board, where the lesson leaves room.
            tour.practiceBoard.point(0.3, 0.8).doubleTap()
            tour.expectPracticeNotes(before + 1, "the practice notes after a double tap")
                .expectPractised()
        case "pinchToResize":
            let start = note.frame.width
            note.pinch(withScale: 1.4, velocity: 1)
            tour.expectPractised()
            XCTAssertGreaterThan(note.frame.width, start + 20, "the note didn't grow")
        case "dragToBin":
            note.point(0.5, 0.5).press(
                forDuration: 0.2, thenDragTo: tour.practiceBin, withVelocity: .slow,
                thenHoldForDuration: 0.3)
            tour.expectPracticeNotes(
                before - 1, "the practice notes after one went in the bin"
            )
            .expectPractised()
            .undo()
            .expectPracticeNotes(before, "the practice notes after Undo")
        case "pinchToCrumple":
            note.pinch(withScale: 0.1, velocity: -3)
            tour.expectPracticeNotes(before - 1, "the practice notes after a crumple")
                .expectPractised()
        default:
            XCTFail("No practice for the \(lesson) page")
        }
    }

    /// The way on in light and dark mode: filled on the welcome page, which has no gesture to do,
    /// and not on a lesson's until its gesture is done.
    func testTheWayOnCanBeReadInLightAndDark() {
        let device = XCUIDevice.shared
        let appearance = device.appearance
        addTeardownBlock { @MainActor in device.appearance = appearance }

        let tour = launchTheTour()
        for mode in [XCUIDevice.Appearance.light, .dark] {
            step("On the welcome page, in \(mode == .dark ? "dark" : "light") mode") {
                device.appearance = mode
                settle(1)
                tour.expectReadableAdvance()
            }
        }
        let lesson = A11y.Tour.lessonPages[0]
        step("On a lesson, still in dark mode, before and after its gesture") {
            tour.advance(to: lesson)
                .expectReadableAdvance()
            practise(lesson, on: tour)
            settle(1)
            tour.expectReadableAdvance()
        }
    }

    /// Skipped, the tour stays away after a relaunch. Show Me How, on the empty board, passes
    /// the accessibility audit and puts the tour back up, as the list of boards does.
    func testSkippedTheTourStaysAwayUntilShowMeHowOrTheListOfBoards() throws {
        let canvas = step("Skipped, the tour stays away after a relaunch") {
            launchTheTour()
                .skip()
            app.terminate()
            // Nothing preset, so what the app wrote is what is read: a preset hides the app's own
            // writes.
            app = .underTest(tour: .whateverStuck)
            app.launch()
            return Canvas(app: app)
                .awaiting()
                .check {
                    XCTAssertFalse(
                        Tour(app: $0.app).isShowing, "The tour came back after being skipped")
                }
        }
        try step("Show Me How passes the audit and puts the tour back up") {
            canvas.tourButton.awaiting("Show Me How, on the empty board")
            try canvas.audit()
                .openTour()
                .skip()
        }
        step("So does the list of boards") {
            canvas.showBoards()
                .openTour()
                .skip()
        }
    }
}
