import Foundation

struct CircuitGenerationRequest: Codable, Hashable, Sendable {
    var rounds: Int
    var targetMinutes: Int
    var movementTypes: [MovementType]
    var bells: [BellWeight]
}

/// Rules-based circuit builder. Paid, later. Returns a snapshot the app can save as a `Circuit`.
protocol CircuitGenerating: Sendable {
    func generate(_ request: CircuitGenerationRequest) async throws -> CircuitSnapshot
}

struct UnavailableCircuitGenerator: CircuitGenerating {
    func generate(_ request: CircuitGenerationRequest) async throws -> CircuitSnapshot {
        throw ServiceUnavailable.notImplemented(feature: "Circuit generator")
    }
}
