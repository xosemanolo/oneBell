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
            log.circuit = try fetchCircuit(id: circuitID)
        }

        for item in draft.results {
            let result = ExerciseResult(
                sortOrder: item.sortOrder,
                exerciseName: item.exerciseName,
                targetReps: item.targetReps,
                isUnilateral: item.isUnilateral,
                repsByRound: item.repsByRound,
                bellWeight: item.bellWeight
            )
            context.insert(result)
            if let exerciseID = item.exerciseID {
                result.exercise = try fetchExercise(id: exerciseID)
            }
            result.log = log
        }

        try context.save()
        return log.snapshot()
    }

    func attachHealthWorkout(_ workoutID: UUID, toLog logID: UUID) throws {
        guard let log = try context.fetch(FetchDescriptor<WorkoutLog>()).first(where: { $0.uuid == logID }) else {
            return
        }
        log.healthWorkoutID = workoutID
        try context.save()
    }

    func recent(limit: Int) throws -> [WorkoutLogSnapshot] {
        guard limit > 0 else { return [] }
        var descriptor = FetchDescriptor<WorkoutLog>(
            sortBy: [SortDescriptor(\.performedAt, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        return try context.fetch(descriptor).map { $0.snapshot() }
    }

    func lastWeight(forExerciseID id: UUID) throws -> BellWeight? {
        var descriptor = FetchDescriptor<WorkoutLog>(
            sortBy: [SortDescriptor(\.performedAt, order: .reverse)]
        )
        let logs = try context.fetch(descriptor)
        for log in logs {
            guard let result = log.orderedResults.first(where: { $0.exercise?.uuid == id }) else {
                continue
            }
            if let weight = result.bellWeight {
                return weight
            }
            if log.didRecordWeight, log.weightValue > 0 {
                return log.bellWeight
            }
            return nil
        }
        return nil
    }

    private func fetchCircuit(id: UUID) throws -> Circuit? {
        try context.fetch(FetchDescriptor<Circuit>()).first { $0.uuid == id }
    }

    private func fetchExercise(id: UUID) throws -> Exercise? {
        try context.fetch(FetchDescriptor<Exercise>()).first { $0.uuid == id }
    }
}
