import SwiftData
import XCTest
@testable import oneBell

final class StoreTests: XCTestCase {
    @MainActor private var container: ModelContainer?

    @MainActor
    private func makeContext() throws -> ModelContext {
        let container = try ModelContainerFactory.make(inMemory: true)
        self.container = container
        return container.mainContext
    }

    @MainActor
    func testSeedInsertsTheLibraryOnceAndOrdersTheHomeCircuit() throws {
        let context = try makeContext()
        try SeedService.seedIfNeeded(in: context)
        try SeedService.seedIfNeeded(in: context)

        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        XCTAssertEqual(exercises.count, ExerciseLibrary.all.count)
        XCTAssertTrue(exercises.allSatisfy { $0.isCustom == false })

        let circuits = try context.fetch(FetchDescriptor<Circuit>())
        XCTAssertEqual(circuits.count, 1)
        let home = try XCTUnwrap(circuits.first)
        XCTAssertEqual(home.name, "Home Circuit")
        XCTAssertTrue(home.isSeeded)
        XCTAssertEqual(home.rounds, 3)
        XCTAssertEqual(home.restBetweenRounds, 60)
        XCTAssertEqual(home.orderedSteps.map(\.sortOrder), [0, 1, 2, 3, 4])
        let names = try home.orderedSteps.map { try XCTUnwrap($0.exercise?.name) }
        XCTAssertEqual(
            names,
            [
                "Corkscrew",
                "Thruster",
                "Row, Rotate, High Pull, Rotate",
                "Clean to Prisoner Squat",
                "Single-Arm Swing Squat",
            ]
        )
        XCTAssertEqual(home.orderedSteps.map(\.repsLabel), ["10/side", "10", "10/side", "10", "10/side"])
        XCTAssertEqual(home.snapshot().steps.map(\.exerciseName), names)
    }

    @MainActor
    func testStepsSortBySortOrderRatherThanInsertion() throws {
        let context = try makeContext()
        let swing = Exercise(name: "Swing", movementType: .hipHingeSwing, isUnilateral: false)
        let squat = Exercise(name: "Squat", movementType: .squatThruster, isUnilateral: false)
        context.insert(swing)
        context.insert(squat)

        let circuit = Circuit(name: "Order", rounds: 2, restBetweenRounds: 30, notes: "")
        context.insert(circuit)

        let later = CircuitExercise(sortOrder: 1, targetReps: 8)
        context.insert(later)
        later.exercise = squat
        later.circuit = circuit

        let earlier = CircuitExercise(sortOrder: 0, targetReps: 15)
        context.insert(earlier)
        earlier.exercise = swing
        earlier.circuit = circuit
        try context.save()

        let saved = try XCTUnwrap(try context.fetch(FetchDescriptor<Circuit>()).first { $0.name == "Order" })
        let names = try saved.orderedSteps.map { try XCTUnwrap($0.exercise?.name) }
        XCTAssertEqual(names, ["Swing", "Squat"])
        XCTAssertEqual(saved.orderedSteps.map(\.targetReps), [15, 8])
    }

    @MainActor
    func testLogKeepsWeightUnitResultsAndSurvivesCircuitDeletion() throws {
        let context = try makeContext()
        try SeedService.seedIfNeeded(in: context)
        let home = try XCTUnwrap(try context.fetch(FetchDescriptor<Circuit>()).first)
        let store = SwiftDataWorkoutLogStore(context: context)
        let performedAt = Date(timeIntervalSince1970: 1_700_000_000)

        let recorded = try store.record(
            WorkoutLogDraft(
                circuitID: home.uuid,
                circuitName: home.name,
                performedAt: performedAt,
                roundsCompleted: 3,
                durationSeconds: 30 * 60,
                bellWeight: BellWeight(value: 16, unit: .kilograms),
                results: home.orderedSteps.enumerated().map { index, step in
                    ExerciseResultDraft(
                        exerciseID: step.exercise?.uuid,
                        exerciseName: step.exercise?.name ?? "",
                        sortOrder: index,
                        targetReps: step.targetReps,
                        repsByRound: [10, 10, 10],
                        isUnilateral: step.exercise?.isUnilateral ?? false
                    )
                }
            )
        )
        XCTAssertEqual(recorded.circuitID, home.uuid)
        XCTAssertEqual(recorded.bellWeight, BellWeight(value: 16, unit: .kilograms))
        XCTAssertEqual(recorded.results.map(\.repsByRound), Array(repeating: [10, 10, 10], count: 5))

        context.delete(home)
        try context.save()

        let saved = try XCTUnwrap(try context.fetch(FetchDescriptor<WorkoutLog>()).first)
        XCTAssertNil(saved.circuit)
        XCTAssertEqual(saved.circuitName, "Home Circuit")
        XCTAssertEqual(saved.performedAt, performedAt)
        XCTAssertEqual(saved.bellWeight.formatted, "16 kg")
        XCTAssertEqual(saved.roundsCompleted, 3)
        XCTAssertEqual(saved.durationSeconds, 1800)
        XCTAssertEqual(saved.orderedResults.map(\.exerciseName), recorded.results.map(\.exerciseName))
        XCTAssertEqual(try XCTUnwrap(saved.orderedResults.first?.exercise?.name), "Corkscrew")
        XCTAssertEqual(saved.snapshot().circuitID, nil)
        XCTAssertEqual(try context.fetch(FetchDescriptor<Exercise>()).count, ExerciseLibrary.all.count)
        XCTAssertEqual(try context.fetch(FetchDescriptor<Circuit>()).count, 0)

        let newest = try store.recent(limit: 1)
        XCTAssertEqual(newest.map(\.circuitName), ["Home Circuit"])
        XCTAssertTrue(try store.recent(limit: 0).isEmpty)
    }

    @MainActor
    func testResultsSortBySortOrderAndKeepPounds() throws {
        let context = try makeContext()
        let store = SwiftDataWorkoutLogStore(context: context)
        let snapshot = try store.record(
            WorkoutLogDraft(
                circuitID: nil,
                circuitName: "Order",
                performedAt: Date(timeIntervalSince1970: 1_700_000_100),
                roundsCompleted: 1,
                durationSeconds: 60,
                bellWeight: BellWeight(value: 53, unit: .pounds),
                results: [
                    ExerciseResultDraft(
                        exerciseID: nil,
                        exerciseName: "Second",
                        sortOrder: 1,
                        targetReps: 5,
                        repsByRound: [5],
                        isUnilateral: false
                    ),
                    ExerciseResultDraft(
                        exerciseID: nil,
                        exerciseName: "First",
                        sortOrder: 0,
                        targetReps: 10,
                        repsByRound: [10, 9],
                        isUnilateral: true
                    ),
                ]
            )
        )

        XCTAssertEqual(snapshot.bellWeight, BellWeight(value: 53, unit: .pounds))
        XCTAssertNil(snapshot.circuitID)
        XCTAssertEqual(snapshot.results.map(\.exerciseName), ["First", "Second"])
        XCTAssertEqual(snapshot.results.map(\.repsByRound), [[10, 9], [5]])
        XCTAssertEqual(snapshot.results.map(\.isUnilateral), [true, false])
    }

    @MainActor
    func testNonPositiveBellWeightIsRejected() throws {
        let context = try makeContext()
        let store = SwiftDataWorkoutLogStore(context: context)
        let draft = WorkoutLogDraft(
            circuitID: nil,
            circuitName: "Empty",
            performedAt: .now,
            roundsCompleted: 1,
            durationSeconds: 60,
            bellWeight: BellWeight(value: 0, unit: .kilograms),
            results: []
        )

        XCTAssertThrowsError(try store.record(draft)) { error in
            guard case LogValidationError.nonPositiveWeight = error else {
                return XCTFail("Expected a non-positive weight error, got \(error)")
            }
        }
        XCTAssertTrue(try context.fetch(FetchDescriptor<WorkoutLog>()).isEmpty)
    }

    @MainActor
    func testDuplicateExerciseNamesAreRejected() throws {
        let context = try makeContext()
        try SeedService.seedIfNeeded(in: context)
        let store = SwiftDataExerciseStore(context: context)
        let libraryCount = try context.fetch(FetchDescriptor<Exercise>()).count

        try assertDuplicate(store.create(draft(name: "Halo"))) { name in
            XCTAssertEqual(name, "Halo")
        }
        XCTAssertEqual(try context.fetch(FetchDescriptor<Exercise>()).count, libraryCount)

        let swing = try store.create(draft(name: "Swing"))
        XCTAssertEqual(swing.name, "Swing")
        try assertDuplicate(store.create(draft(name: "swing "))) { name in
            XCTAssertEqual(name, "swing")
        }

        try assertDuplicate(store.rename(exerciseID: swing.id, to: " HALO ")) { name in
            XCTAssertEqual(name, "HALO")
        }
        let storedSwing = try XCTUnwrap(try context.fetch(FetchDescriptor<Exercise>()).first { $0.uuid == swing.id })
        XCTAssertEqual(storedSwing.name, "Swing")
        let renamed = try store.rename(exerciseID: swing.id, to: "  Swing  ")
        XCTAssertEqual(renamed.name, "Swing")

        XCTAssertThrowsError(try store.create(draft(name: "   "))) { error in
            guard case ExerciseStoreError.emptyName = error else {
                return XCTFail("Expected an empty name error, got \(error)")
            }
        }

        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        XCTAssertEqual(exercises.filter { ExerciseName.key($0.name) == "halo" }.count, 1)
        XCTAssertEqual(exercises.filter { ExerciseName.key($0.name) == "swing" }.count, 1)
        let halo = try XCTUnwrap(exercises.first { $0.name == "Halo" })
        XCTAssertFalse(halo.isCustom)
        XCTAssertEqual(halo.movementType, .armPressRow)
    }

    @MainActor
    func testPlanClampsAndReadsEditedCircuitSettings() throws {
        let context = try makeContext()
        let circuit = Circuit(name: "Edited", rounds: 40, restBetweenRounds: 900, notes: "")
        context.insert(circuit)

        var plan = WorkoutPlan.make(circuit: circuit) { _ in nil }
        XCTAssertEqual(plan.rounds, 10)
        XCTAssertEqual(plan.restSeconds, 300)

        circuit.rounds = 0
        circuit.restBetweenRounds = -15
        plan = WorkoutPlan.make(circuit: circuit) { _ in nil }
        XCTAssertEqual(plan.rounds, 1)
        XCTAssertEqual(plan.restSeconds, 0)

        circuit.rounds = 4
        circuit.restBetweenRounds = 45
        plan = WorkoutPlan.make(circuit: circuit) { _ in nil }
        XCTAssertEqual(plan.rounds, 4)
        XCTAssertEqual(plan.restSeconds, 45)
    }

    @MainActor
    func testLastWeightComesFromTheMostRecentLogForThatExercise() throws {
        let context = try makeContext()
        try SeedService.seedIfNeeded(in: context)
        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        let halo = try XCTUnwrap(exercises.first { $0.name == "Halo" })
        let squat = try XCTUnwrap(exercises.first { $0.name == "Goblet Squat" })
        let store = SwiftDataWorkoutLogStore(context: context)

        _ = try store.record(log(exercise: halo, at: 1_000, logWeight: BellWeight(value: 16, unit: .kilograms), resultWeight: nil))
        _ = try store.record(log(exercise: squat, at: 1_000, logWeight: BellWeight(value: 20, unit: .kilograms), resultWeight: nil))
        XCTAssertEqual(try store.lastWeight(forExerciseID: halo.uuid), BellWeight(value: 16, unit: .kilograms))

        _ = try store.record(log(
            exercise: halo,
            at: 2_000,
            logWeight: BellWeight(value: 16, unit: .kilograms),
            resultWeight: BellWeight(value: 24, unit: .kilograms)
        ))
        XCTAssertEqual(try store.lastWeight(forExerciseID: halo.uuid), BellWeight(value: 24, unit: .kilograms))
        XCTAssertEqual(try store.lastWeight(forExerciseID: squat.uuid), BellWeight(value: 20, unit: .kilograms))

        _ = try store.record(log(exercise: halo, at: 3_000, logWeight: nil, resultWeight: nil))
        XCTAssertNil(try store.lastWeight(forExerciseID: halo.uuid))
        XCTAssertEqual(try store.lastWeight(forExerciseID: squat.uuid), BellWeight(value: 20, unit: .kilograms))
    }

    @MainActor
    private func log(
        exercise: Exercise,
        at time: TimeInterval,
        logWeight: BellWeight?,
        resultWeight: BellWeight?
    ) -> WorkoutLogDraft {
        WorkoutLogDraft(
            circuitID: nil,
            circuitName: "Weight",
            performedAt: Date(timeIntervalSince1970: time),
            roundsCompleted: 1,
            durationSeconds: 60,
            bellWeight: logWeight,
            results: [
                ExerciseResultDraft(
                    exerciseID: exercise.uuid,
                    exerciseName: exercise.name,
                    sortOrder: 0,
                    targetReps: 10,
                    repsByRound: [10],
                    isUnilateral: exercise.isUnilateral,
                    bellWeight: resultWeight
                ),
            ]
        )
    }

    @MainActor
    private func draft(name: String) -> ExerciseDraft {
        ExerciseDraft(name: name, movementType: .hipHingeSwing, isUnilateral: true)
    }

    @MainActor
    private func assertDuplicate(
        _ operation: @autoclosure () throws -> ExerciseSnapshot,
        file: StaticString = #filePath,
        line: UInt = #line,
        check: (String) -> Void
    ) throws {
        XCTAssertThrowsError(try operation(), file: file, line: line) { error in
            guard case ExerciseStoreError.duplicateName(let name) = error else {
                return XCTFail("Expected duplicateName, got \(error)", file: file, line: line)
            }
            check(name)
        }
    }
}
