import SchemaTesting
import Testing

@testable import StickyNotes

/// The unit tests are hosted in the app, which opens its store before any test does. On a Mac that
/// host is the person's own copy of the app, so the store it opens here must be neither theirs nor
/// synced.
@MainActor
@Suite("The store under the unit tests")
struct TestHostStoreTests {
    @Test("The app opens a store in memory that never syncs")
    func theTestsNeverOpenTheRealStore() {
        #expect(TestHostStore.problems(StickyNotesApp.openStore()) == [])
    }
}
