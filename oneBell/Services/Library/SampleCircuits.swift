import Foundation

struct CircuitBlueprint: Codable, Hashable, Identifiable, Sendable {
    struct Step: Codable, Hashable, Identifiable, Sendable {
        var id: UUID
        var exerciseName: String
        var targetReps: Int
    }

    var id: UUID
    var name: String
    var rounds: Int
    var restBetweenRounds: Int
    var notes: String
    var steps: [Step]
}

/// The owner's home session: 3 rounds, about 30 minutes, one or two bells.
enum SampleCircuits {
    static let home = CircuitBlueprint(
        id: UUID.seed("C1EC0011", 1),
        name: "Home Circuit",
        rounds: 3,
        restBetweenRounds: 60,
        notes: "Three rounds, about 30 minutes. Rest 60 seconds between rounds. One bell is enough; use two when a move is bilateral.",
        steps: [
            .init(id: UUID.seed("57E90001", 1), exerciseName: LibraryName.corkscrew, targetReps: 10),
            .init(id: UUID.seed("57E90001", 2), exerciseName: LibraryName.thruster, targetReps: 10),
            .init(id: UUID.seed("57E90001", 3), exerciseName: LibraryName.rowRotateHighPull, targetReps: 10),
            .init(id: UUID.seed("57E90001", 4), exerciseName: LibraryName.cleanToPrisonerSquat, targetReps: 10),
            .init(id: UUID.seed("57E90001", 5), exerciseName: LibraryName.singleArmSwingSquat, targetReps: 10),
        ]
    )
}
