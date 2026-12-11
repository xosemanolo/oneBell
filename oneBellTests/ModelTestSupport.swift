import SwiftData
@testable import oneBell

/// Holds the in-memory container for the whole assertion so the context cannot
/// outlive the store.
@MainActor
enum ModelTestSupport {
    static func withContext(_ body: @MainActor (ModelContext) throws -> Void) throws {
        let container = try ModelContainerFactory.makeInMemory()
        try body(container.mainContext)
    }
}
