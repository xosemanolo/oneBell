import Foundation
import SwiftData

enum ModelContainerFactory {
    static func make(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([
            Exercise.self,
            Circuit.self,
            CircuitExercise.self,
            WorkoutLog.self,
            ExerciseResult.self,
        ])
        let configuration = ModelConfiguration(
            inMemory ? "mem-\(UUID().uuidString)" : "onebell",
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    static func makePersistent() -> ModelContainer {
        do {
            return try make(inMemory: false)
        } catch {
            fatalError("oneBell could not open its store: \(error)")
        }
    }
}
