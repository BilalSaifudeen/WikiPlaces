import Testing

@testable import WikiPlaces

struct AppViewTests {
    @Test func snapshots() {
        assertScreenSnapshots(of: AppView())
    }
}
