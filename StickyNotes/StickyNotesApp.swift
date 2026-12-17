import AppData
import AppTour
import LaunchArguments
import NoteModel
import OSLog
import PurchaseKit
import SwiftData
import SwiftUI

#if canImport(UIKit)
    import UIKit
#endif

@main
struct StickyNotesApp: App {
    private let container: ModelContainer
    /// Where the store opened, for the notice when it isn't where the person's data is kept.
    private let dataLocation: DataLocation
    /// Whether iCloud has an account to sync to; asked only while the store syncs.
    private let iCloud: ICloudAccount?
    @State private var store: NoteStore
    @State private var tourStage = TourStage()
    @State private var pro = Pro()
    @Environment(\.scenePhase) private var phase
    private var tour = TourProgress.app

    init() {
        // Before the store opens: `launchpad cloudkit push-dev` launches the Mac app with
        // `--initialize-cloudkit-schema`, waits for it to push the model and quit. Debug only,
        // since a Release build signs for production, where this can't write.
        #if DEBUG
            CloudKitSchemaPush.runIfRequested(
                models: CurrentSchema.models, containerIdentifier: ICloudContainer.identifier)
        #endif
        let data = Self.openStore()
        let container = data.container
        self.container = container
        dataLocation = data.location
        iCloud = ICloudAccount(
            ifSynced: data.location, containerIdentifier: ICloudContainer.identifier,
            logger: .store)
        let store = NoteStore(context: container.mainContext)
        store.actionName = \.undoName
        store.firstBoard(
            creatingOneNamed: String(
                localized: "My Board", comment: "The name of the board made on first launch."))
        _store = State(initialValue: store)
        #if canImport(UIKit)
            if Self.isMotionless { UIView.setAnimationsEnabled(false) }
        #endif
    }

    /// ``LaunchFlag/noAnimations``: UIKit's animations are turned off in `init`, SwiftUI's by
    /// the root view's transaction.
    private static let isMotionless: Bool = {
        #if DEBUG
            LaunchFlag.noAnimations.isPresent()
        #else
            false
        #endif
    }()

    var body: some Scene {
        // A fixed id: without one the Mac saves the window's frame under the root view's type,
        // which changes with every modifier added to the root, and the size is lost each time.
        WindowGroup(id: "main") {
            BoardsView()
                .dataNotice(dataLocation, items: Self.dataName, account: iCloud)
                .watchesICloudAccount(iCloud)
                .transaction {
                    if Self.isMotionless {
                        $0.animation = nil
                        $0.disablesAnimations = true
                    }
                }
                .foldsStarterBoards()
                .stagesTheTour(.app, size: OnboardingView.macSize) { OnboardingView() }
                .watchesTheStore(pro.purchase, onActive: pro.allowance.rollOver)
                .environment(store)
                .environment(tourStage)
                .environment(pro)
        }
        .modelContainer(container)
        .defaultSize(width: 960, height: 720)
        // Typing saves once it pauses; leaving the foreground saves it now. So does quitting on a
        // Mac, which moves the app to the background before it exits.
        .onChange(of: phase) { _, phase in
            if phase != .active { store.saveText() }
        }
        // In the Help menu of the Mac, and of an iPad's menu bar. Replaces the default item, since
        // there is no help book.
        .commands {
            CommandGroup(replacing: .help) {
                Button {
                    tour.markDue()
                } label: {
                    Text(
                        "Sticky Notes Tour",
                        comment: "The Help menu item that puts the tour of the gestures back up.")
                }
            }
            ProCommands(pro: pro)
        }
    }

    /// What the data notice calls the person's data.
    private static let dataName = LocalizedStringResource(
        "notes",
        comment:
            "Completes the notice when the store didn't open as usual: “Your saved notes couldn’t be opened.”, “Your notes are saved on this device.”"
    )

    static func openStore() -> OpenedData {
        // The unit tests are hosted in this process, and must not touch the reader's notes.
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil {
            return OpenedData(container: memoryFallback(), location: .inMemory(failure: nil))
        }

        let data: OpenedData
        if LaunchFlag.ephemeralStore.isPresent() {
            data = OpenedData(container: memoryFallback(), location: .inMemory(failure: nil))
        } else {
            data = OpenedData.open(
                syncing: !LaunchFlag.noSync.isPresent(), logger: .store,
                onDisk: ModelContainer.onDisk(syncing:), inMemory: ModelContainer.inMemory)
        }

        #if DEBUG
            if LaunchFlag.seedListing.isPresent() {
                SampleData.seedListingIfEmpty(in: data.container.mainContext)
            } else if LaunchFlag.seedStore.isPresent() {
                SampleData.seedIfEmpty(in: data.container.mainContext)
            }
        #endif

        return data
    }

    /// Traps if even an in-memory container fails, which means the schema itself is invalid.
    private static func memoryFallback() -> ModelContainer {
        do {
            return try .inMemory()
        } catch {
            fatalError("Could not create a model container: \(error)")
        }
    }
}

extension Logger {
    fileprivate static let store = Logger(
        subsystem: "com.thebinarykitchen.Stickies", category: "store")
}
