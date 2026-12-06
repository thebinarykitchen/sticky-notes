import AccessibilityIdentifiers
import LaunchArguments
import UITestSupport
import XCTest

/// Which store a launch runs on.
enum StoreKind {
    case ephemeral
    /// The persistent store, for testing persistence across launches. Never synced: it adds
    /// `LaunchFlag.noSync`.
    case onDisk
}

/// Whether a launch makes notes with Apple Intelligence: whether the on-device model runs in
/// the Simulator depends on the Mac hosting it, and what it writes varies.
enum IntelligenceKind {
    /// Not at all, whatever the Mac: the toolbar every other test expects.
    case off
    /// Through a stand-in that makes a note of each line or comma-separated item written (Debug
    /// builds only).
    case fake
}

/// What a launch reads as Pro's state. Every case but ``whateverStuck`` adds
/// `LaunchFlag.noStoreKit`, so a simulator asked what it owns, which answers nothing, doesn't
/// overwrite the preset.
enum ProState: Equatable {
    /// Bought.
    case unlocked
    /// Not bought, with this month's Make Notes untouched: what every other test expects.
    case locked
    /// Not bought, with this month's Make Notes all spent.
    case makeNotesSpent
    /// Not bought, with one Make Notes left this month, so the next run spends the last.
    case oneMakeNotesLeft
    /// No preset and StoreKit asked: for testing what the store says.
    case whateverStuck

    /// The app's `ProFeature.freeMakeNotes`, which this bundle can't import. Changed there and
    /// not here, `ProTests.testTheLastFreeRunOffersProAsItsNotesLand` fails.
    static let freeMakeNotes = 10
}

/// What a launch reads as the tour's stored answer — see `LaunchDefault`.
enum TourState {
    /// Finished or skipped already: the canvas every other test expects.
    case answered
    /// Never answered, as on a fresh install: the tour is up at launch.
    case due
    /// Nothing preset, so what the app last wrote is read: for testing that an answer sticks.
    case whateverStuck
}

@MainActor
extension XCUIApplication {
    /// The app configured for a UI test via launch arguments. Reduce Motion is always on, so
    /// nothing is left animating for a test to wait out — the tour's demonstrations included,
    /// which would otherwise loop for as long as their page is up.
    ///
    /// - Parameters:
    ///   - seeded: Whether to seed sample notes (Debug builds only).
    ///   - store: Ephemeral unless testing persistence.
    ///   - intelligence: Off unless testing making notes.
    ///   - tour: Answered unless testing the tour.
    ///   - hints: Off unless testing them: every lesson known, so no board has a hint over its
    ///     notes.
    ///   - pro: Locked with nothing spent unless testing Pro.
    static func underTest(
        seeded: Bool = false, store: StoreKind = .ephemeral, intelligence: IntelligenceKind = .off,
        tour: TourState = .answered, hints: Bool = false, pro: ProState = .locked
    ) -> XCUIApplication {
        let app = XCUIApplication()
        var flags: [LaunchFlag] = [.reduceMotion, .noAnimations]
        switch store {
        case .ephemeral: flags.append(.ephemeralStore)
        case .onDisk: flags.append(.noSync)
        }
        if seeded { flags.append(.seedStore) }
        switch intelligence {
        case .off: flags.append(.noAppleIntelligence)
        case .fake: flags.append(.fakeAppleIntelligence)
        }
        if pro != .whateverStuck { flags.append(.noStoreKit) }
        app.launchArguments = flags.map(\.rawValue)
        switch tour {
        // The tour version the app is on: `TourProgress.version`.
        case .answered: app.launchArguments += LaunchDefault.onboardingFinished.arguments("1")
        case .due: app.launchArguments += LaunchDefault.onboardingFinished.arguments("0")
        case .whateverStuck: break
        }
        app.launchArguments += LaunchDefault.onboardingKnown.arguments(
            hints ? "" : A11y.Tour.lessonPages.joined(separator: ","))
        // Every key preset: `UserDefaults` outlives the run, unlike the ephemeral store.
        let unlocked = LaunchDefault.proUnlocked
        let used = LaunchDefault.proUsedMakeNotes
        switch pro {
        case .unlocked: app.launchArguments += unlocked.arguments("1") + used.arguments("0")
        case .locked: app.launchArguments += unlocked.arguments("0") + used.arguments("0")
        case .makeNotesSpent:
            app.launchArguments += unlocked.arguments("0") + used.arguments("9999")
        case .oneMakeNotesLeft:
            app.launchArguments +=
                unlocked.arguments("0") + used.arguments("\(ProState.freeMakeNotes - 1)")
        case .whateverStuck: break
        }
        return app
    }
}

/// Base class: launches this suite's app, on top of holding it and stopping at the first failure,
/// and drives it through the screens in `Screens/`.
class AppTestCase: UITestCase {
    /// Launches and waits for the canvas.
    @discardableResult
    func launch(
        seeded: Bool = false, store: StoreKind = .ephemeral, intelligence: IntelligenceKind = .off,
        pro: ProState = .locked
    ) -> Canvas {
        app = .underTest(seeded: seeded, store: store, intelligence: intelligence, pro: pro)
        app.launch()
        return canvas.awaiting()
    }

    /// The canvas of whatever `app` is, for a test that launches it itself.
    var canvas: Canvas { Canvas(app: app) }
}
