import Foundation
import SwiftData

@MainActor
final class SwiftDataWorkoutLogStore: WorkoutLogging {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func record(_ draft: WorkoutLogDraft) throws -> WorkoutLogSnapshot {
        try draft.validate()

        let log = WorkoutLog(
            performedAt: draft.performedAt,
            circuitName: draft.circuitName,
            roundsCompleted: draft.roundsCompleted,
            durationSeconds: draft.durationSeconds,
            bellWeight: draft.bellWeight
        )
        context.insert(log)
        if let circuitID = draft.circuitID {
            log.circuit = try circuit(id: circuitID)
        }

        for item in draft.results {
            let result = ExerciseResult(
                sortOrder: item.sortOrder,
                exerciseName: item.exerciseName,
                targetReps: item.targetReps,
                isUnilateral: item.isUnilateral,
                repsByRound: item.repsByRound
            )
            context.insert(result)
            if let exerciseID = item.exerciseID {
                result.exercise = try exercise(id: exerciseID)
            }
            result.log = log
        }

        try context.save()
        return log.snapshot()
    }

    func recent(limit: Int) throws -> [WorkoutLogSnapshot] {
        guard limit > 0 else { return [] }
        var descriptor = FetchDescriptor<WorkoutLog>(
            sortBy: [SortDescriptor(\.performedAt, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        return try context.fetch(descriptor).map { $0.snapshot() }
    }

    private func circuit(id: UUID) throws -> Circuit? {
        try context.fetch(FetchDescriptor<Circuit>()).first { $0.uuid == id }
    }

    private func exercise(id: UUID) throws -> Exercise? {
        try context.fetch(FetchDescriptor<Exercise>()).first { $0.uuid == id }
    }
}
