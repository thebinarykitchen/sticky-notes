import AccessibilityIdentifiers
import UITestSupport
import XCTest

/// The hint at the foot of a board for a gesture the tour was skipped past.
final class LessonHintTests: AppTestCase {
    /// Nothing known, and a board with notes on it: the first lesson is hinted, with a way to
    /// put it away.
    func testAGestureNotYetDoneIsHinted() {
        app = .underTest(seeded: true, hints: true)
        app.launch()

        canvas.awaiting()
            .check {
                $0.lessonHint.awaiting("the hint")
                XCTAssertTrue(
                    $0.app.buttons[A11y.Canvas.lessonHintDismiss].exists, "a hint with no way off")
            }
    }
}
