import Foundation

/// A circuit the generator (or the seeder) can describe without touching SwiftData.
/// Steps point at exercise catalog ids. `CircuitBuilder` turns a draft into models.
struct CircuitDraft: Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var rounds: Int
    var restBetweenRounds: TimeInterval
    var notes: String?
    var steps: [Step]

    struct Step: Equatable, Sendable {
        var exerciseCatalogID: String
        var targetReps: Int
    }
}

/// Inputs for the later rules-based generator. Paid feature; the free tier does not call this.
struct CircuitGenerationRequest: Equatable, Sendable {
    var minutes: Int
    var rounds: Int
    /// 1 or 2 kettlebells.
    var bellCount: Int
    var movementTypes: [MovementType]
}

/// Produces a `CircuitDraft`. The rules engine will adopt this later.
/// Screens should persist the draft through `CircuitBuilder` rather than
/// talking to SwiftData from the generator.
protocol CircuitGenerating: Sendable {
    func generate(_ request: CircuitGenerationRequest) async throws -> CircuitDraft
}

enum CircuitGeneratorError: Error, Equatable, Sendable {
    case unavailable
}

/// Bound in the composition root until the generator exists.
struct UnavailableCircuitGenerator: CircuitGenerating, Sendable {
    func generate(_: CircuitGenerationRequest) async throws -> CircuitDraft {
        throw CircuitGeneratorError.unavailable
    }
}
