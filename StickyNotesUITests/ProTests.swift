import AccessibilityIdentifiers
import PurchaseUITesting
import UITestSupport
import XCTest

/// What is free, what asks for Pro, and the sheet that asks. Every launch passes
/// `--no-storekit`, so the price never loads and the sheet offers Try Again; buying itself is
/// `PurchaseTests`', against `SKTestSession`.
///
/// Uses the sample boards: "Home", with the yellow "Buy oat milk", then "Work".
final class ProTests: AppTestCase {
    // MARK: - Boards and colors

    /// The samples are two boards; the third is free, and the fourth asks rather than prompting
    /// for a name, New Board never drawn dead. The sheet passes the accessibility audit. A board
    /// deleted frees its place. A color only Pro has is shown on the sheet, not written: the
    /// note is still yellow; a free one is just chosen.
    func testWithoutProAFourthBoardAndAProColorOfferPro() throws {
        let canvas = launch(seeded: true)

        let boards = try step("The third board is free; the fourth offers Pro") {
            let boards = canvas.showBoards()
                .addBoard("Groceries")
                .showBoards()
            let sheet = boards.addBoardExpectingPro()
            // On an iPad the sheet leaves the board in view behind its dimming, hidden from
            // accessibility while the sheet is up: the audit reads that text and finds no element
            // for it ("Potentially inaccessible text", with none). Seen on iOS 27; the same sheet
            // passes on an iPhone, where it covers everything.
            return try sheet.audit { issue in
                issue.auditType == .elementDetection && issue.element == nil
            }
            .close()
            .check { XCTAssertFalse($0.row("Untitled Board").exists) }
        }
        step("A board deleted frees its place") {
            boards.delete("Groceries")
                .addBoard("Garden")
                .expectNoProSheet("the third board, again, asked for Pro")
        }
        step("A Pro color offers Pro, and the note stays yellow") {
            let home = canvas.openBoard("Home")
            home.chooseExpectingPro(
                "Purple", fromTheMenuOf: home.note(saying: "Buy oat milk").awaiting("a seeded note")
            )
            .close()
            .check { XCTAssertEqual($0.note(saying: "Buy oat milk").label, "Yellow note") }
        }
        step("A free color is just chosen") {
            canvas.choose("Green", fromTheMenuOf: canvas.note(saying: "Buy oat milk"))
                .closeTheMenu()
                .expectNoProSheet("a free color asked for Pro")
                .check { XCTAssertEqual($0.note(saying: "Buy oat milk").label, "Green note") }
        }
    }

    func testWithProBoardsAreUnlimitedAndEveryColorIsChosen() {
        let canvas = launch(seeded: true, pro: .unlocked)

        step("Every color is chosen") {
            canvas.choose(
                "Purple",
                fromTheMenuOf: canvas.note(saying: "Buy oat milk").awaiting("a seeded note")
            )
            .closeTheMenu()
            .expectNoProSheet("Pro offered to a reader who has it")
            .check { XCTAssertEqual($0.note(saying: "Buy oat milk").label, "Purple note") }
        }
        step("Boards are unlimited") {
            canvas.showBoards()
                .addBoard("Groceries")
                .showBoards()
                .addBoard("Garden")
                .expectNoProSheet("Pro offered to a reader who has it")
        }
    }

    // MARK: - Make Notes

    /// Spent, Make Notes is still drawn, and offers Pro rather than its sheet.
    func testSpentMakeNotesOffersPro() {
        launch(intelligence: .fake, pro: .makeNotesSpent)
            .openMakeNotesExpectingPro()
    }

    /// The last free run makes its notes, and offers Pro as they land.
    func testTheLastFreeRunOffersProAsItsNotesLand() {
        launch(intelligence: .fake, pro: .oneMakeNotesLeft)
            .openMakeNotes()
            .write("Milk, Eggs")
            .addNotesExpectingPro()
            .close()
            .expectNote("Milk", "the first note")
            .expectNote("Eggs", "the second note")
    }

    // MARK: - The sheet

    /// Under `--no-storekit` a restore finds nothing, as a store with nothing to restore would.
    func testTheListOffersProAndRestoreSaysWhatItFound() {
        let boards = launch().showBoards()

        step("Beside Pro's row, Restore Purchases, for an account that bought it before") {
            boards.restoreButton.awaiting("Restore Purchases, under the boards")
        }
        step("Pro's row sells it, and a restore says what it found") {
            boards.openPro()
                .check {
                    XCTAssertTrue(
                        $0.app.buttons[A11y.Pro.retryButton].exists, "no price, and no way to retry"
                    )
                }
                .restore()
        }
    }

    func testWithProTheListSaysSo() {
        launch(pro: .unlocked)
            .showBoards()
            .check {
                let row = $0.proRow.awaiting("Pro's row")
                XCTAssertTrue(row.label.contains("Unlocked"), "the row says \(row.label)")
                row.tap()
                XCTAssertFalse($0.app.find(A11y.Pro.sheet).waitForExistence(timeout: 1))
                // Still there once bought: App Review looks for it whatever the account has.
                $0.restoreButton.awaiting("Restore Purchases, under the boards")
            }
    }
}
