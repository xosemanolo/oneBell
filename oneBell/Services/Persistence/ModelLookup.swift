import Foundation
import SwiftData

/// Fetches by catalog id. Shared by seeding, the circuit builder, and tests.
@MainActor
enum ModelLookup {
    static func exercise(catalogID: String, in context: ModelContext) throws -> Exercise? {
        let identifier = catalogID
        var descriptor = FetchDescriptor<Exercise>(
            predicate: #Predicate<Exercise> { exercise in
                exercise.catalogID == identifier
            }
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    static func circuit(catalogID: String, in context: ModelContext) throws -> Circuit? {
        let identifier = catalogID
        var descriptor = FetchDescriptor<Circuit>(
            predicate: #Predicate<Circuit> { circuit in
                circuit.catalogID == identifier
            }
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}
