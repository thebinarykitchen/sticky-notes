import AccessibilityIdentifiers
import UITestSupport
import XCTest

/// Run against a Release build by `preflight --stage runtime`, so nothing here leans on a Debug
/// launch flag: no seed, no stand-in model. Each method maps to a finding by name in
/// `launchpad.json`'s `preflight.tests.runtimeChecks`: rename one here and rename it there, or its
/// finding falls back to `runtime.<methodName>`.
final class PreflightTests: AppTestCase {
    @discardableResult
    private func launchAsShipped(
        store: StoreKind = .ephemeral, tour: TourState = .answered, contentSize: String? = nil
    ) -> Canvas {
        app = .underTest(store: store, tour: tour)
        if let contentSize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize]
        }
        app.launch()
        return canvas
    }

    func testColdLaunchWithNoArgumentsComesUp() {
        app = XCUIApplication()
        app.launch()

        XCTAssertEqual(app.state, .runningForeground, "The app did not come up")
        let arrived = XCUIElement.waitForAny([canvas.surface, Tour(app: app).anchor], timeout: 20)
        XCTAssertTrue(arrived, "Came up on nothing recognizable")
    }

    /// A first launch has the tour, and behind it a board with nothing on it.
    func testAFirstLaunchOpensOnTheTourAndAnEmptyBoard() {
        launchAsShipped(tour: .due)
        Tour(app: app)
            .awaiting()
            .skip()
            .expectEmpty("the empty board's invitation")
            .check { XCTAssertEqual($0.notes.count, 0, "a first launch starts with no notes") }
    }

    /// On the real store. Cleans up after itself, so it is safe on a store that holds notes.
    func testWhatIsWrittenSurvivesARelaunch() {
        let text = "Relaunch \(UUID().uuidString.prefix(8))"

        step("A note written on the real store") {
            launchAsShipped(store: .onDisk)
                .awaiting()
                .addNote(saying: text)
        }
        let canvas = step("Left and relaunched, the note is still there") {
            // Into the background first, as anyone leaving does, which saves typing that hasn't
            // paused yet; then gone. Terminating straight away beats the save.
            XCUIDevice.shared.press(.home)
            XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10), "the app never left")
            app.terminate()
            let canvas = launchAsShipped(store: .onDisk)
            XCTAssertEqual(app.state, .runningForeground, "The store did not open on a relaunch")
            return canvas.expectNote(text, "the note after a relaunch")
        }
        step("Clean up the persistent store") {
            canvas.delete(canvas.note(saying: text))
        }
    }

    func testTheListSaysTheVersionAndOffersSupportAndPrivacy() {
        launchAsShipped()
            .awaiting()
            .showBoards()
            .revealAbout()
            .check {
                $0.app.find(A11y.About.privacyLink).awaiting("the privacy policy")
                $0.app.find(A11y.About.supportLink).awaiting("the way to reach a person")
                $0.app.find(A11y.About.versionRow).awaiting("the version the reader is running")
            }
    }

    /// Screens the other suites' audits can't reach in a Release build.
    func testEveryScreenPassesTheAccessibilityAudit() throws {
        // Clipping and Dynamic Type are `testNothingClipsAtTheLargestDynamicType`'s.
        let audited = XCUIAccessibilityAuditType.all.subtracting([.textClipped, .dynamicType])

        try step("The board, and the list of boards") {
            try launchAsShipped()
                .awaiting()
                .audit(for: audited)
                .showBoards()
                .audit(for: audited)
        }
        try step("The tour a first launch opens on") {
            app.terminate()
            launchAsShipped(tour: .due)
            try Tour(app: app)
                .awaiting()
                .audit()
        }
    }

    func testNothingClipsAtTheLargestDynamicType() throws {
        try launchAsShipped(contentSize: ContentSize.largest)
            .awaiting()
            .audit(for: [.textClipped, .dynamicType])
            .showBoards()
            .audit(for: [.textClipped, .dynamicType]) { issue in
                // A row's `Label` wraps around its icon and is reported as clipped, but draws all
                // of its words at this size (seen on iOS 27, iPhone 17). Only these two rows: the
                // board a first launch makes, and Pro's.
                guard issue.auditType == .textClipped, let label = issue.element?.label else {
                    return false
                }
                return label.hasPrefix("My Board") || label.hasPrefix("Sticky Notes Pro")
            }
    }

    /// The canvas's verbs are gestures, so this checks each has a control: `+` for the double tap,
    /// and the note's menu for a pinch or a drag onto the bin.
    func testEveryVerbIsReachableWithoutAGesture() {
        let canvas = launchAsShipped()
            .awaiting()
            .check { XCTAssertEqual($0.notes.count, 0, "the board starts empty") }

        step("+ adds a note") {
            canvas.addNote(saying: "Verbs")
                .stopWriting()
        }
        step("Its menu deletes it") {
            canvas.delete(canvas.note(saying: "Verbs"))
        }
    }
}
