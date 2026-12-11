import Foundation
import SwiftData

/// Builds the on-device SwiftData stack. CloudKit stays off; a future sync
/// client implements `RemoteSyncing` beside this store instead of turning on
/// SwiftData's automatic sync.
enum ModelContainerFactory {
    static let schema = Schema([
        Exercise.self,
        Circuit.self,
        CircuitExercise.self,
        WorkoutLog.self,
        ExerciseResult.self,
    ])

    static func makePersistent() throws -> ModelContainer {
        let configuration = ModelConfiguration(
            "oneBell",
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    static func makeInMemory() throws -> ModelContainer {
        let configuration = ModelConfiguration(
            "oneBell-memory-\(UUID().uuidString)",
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    @MainActor
    static func makePreview() throws -> ModelContainer {
        let container = try makeInMemory()
        try SeedLibrary.seedIfNeeded(in: container.mainContext)
        return container
    }

    @MainActor
    static var preview: ModelContainer {
        do {
            return try makePreview()
        } catch {
            fatalError("Preview store failed: \(error)")
        }
    }
}
