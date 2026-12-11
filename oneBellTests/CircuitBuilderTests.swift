import SwiftData
import XCTest
@testable import oneBell

final class CircuitBuilderTests: XCTestCase {
    @MainActor private var container: ModelContainer?

    @MainActor
    private func makeContext() throws -> ModelContext {
        let container = try ModelContainerFactory.make(inMemory: true)
        self.container = container
        return container.mainContext
    }

    func testValidationRejectsEmptyNameAndMissingSteps() {
        var draft = CircuitDraft.newCircuit()
        XCTAssertEqual(draft.validation, .emptyName)
        XCTAssertFalse(draft.canSave)

        draft.name = "   "
        XCTAssertEqual(draft.validation, .emptyName)

        draft.name = "Morning"
        XCTAssertEqual(draft.validation, .noExercises)

        draft.addStep(
            exerciseID: UUID(),
            exerciseName: "Swing",
            countsPerSide: true,
            referenceVideoURL: nil,
            targetReps: 0
        )
        XCTAssertEqual(draft.validation, .ready)
        XCTAssertEqual(draft.steps.first?.targetReps, 1)
        XCTAssertEqual(StepLimits.clampedReps(80), 50)
        XCTAssertEqual(StepLimits.clampedReps(10), 10)
    }

    func testReorderAndDeleteRenormalizePositions() {
        var draft = CircuitDraft.newCircuit()
        draft.name = "Order"
        for name in ["A", "B", "C"] {
            draft.addStep(
                exerciseID: UUID(),
                exerciseName: name,
                countsPerSide: false,
                referenceVideoURL: nil
            )
        }

        draft.moveSteps(from: IndexSet(integer: 0), to: 3)
        XCTAssertEqual(draft.steps.map(\.exerciseName), ["B", "C", "A"])
        XCTAssertEqual(draft.steps.map(\.position), [0, 1, 2])

        draft.deleteSteps(at: IndexSet(integer: 0))
        XCTAssertEqual(draft.steps.map(\.exerciseName), ["C", "A"])
        XCTAssertEqual(draft.steps.map(\.position), [0, 1])
    }

    func testReferenceLinksAllowOnlyHTTP() throws {
        XCTAssertNil(try ReferenceLink.parse(nil))
        XCTAssertNil(try ReferenceLink.parse("   "))
        let reel = try XCTUnwrap(try ReferenceLink.parse(" https://instagram.com/reel/abc "))
        XCTAssertEqual(reel.scheme, "https")
        XCTAssertEqual(reel.host, "instagram.com")
        XCTAssertThrowsError(try ReferenceLink.parse("ftp://example.com/video"))
        XCTAssertThrowsError(try ReferenceLink.parse("javascript:alert(1)"))
        XCTAssertThrowsError(try ReferenceLink.parse("instagram.com/reel/abc"))
    }

    @MainActor
    func testCreateCircuitAndRejectInvalidDrafts() throws {
        let context = try makeContext()
        try SeedService.seedIfNeeded(in: context)
        let swing = try XCTUnwrap(try context.fetch(FetchDescriptor<Exercise>()).first { $0.name == "One-Arm Swing" })
        let store = SwiftDataCircuitStore(context: context)

        var draft = CircuitDraft.newCircuit()
        draft.name = "  Morning  "
        XCTAssertThrowsError(try store.save(draft)) { error in
            guard case CircuitSaveError.noExercises = error else {
                return XCTFail("Expected noExercises, got \(error)")
            }
        }
        draft.steps = []
        draft.name = "   "
        draft.addStep(
            exerciseID: swing.uuid,
            exerciseName: swing.name,
            countsPerSide: true,
            referenceVideoURL: nil,
            targetReps: 12
        )
        XCTAssertThrowsError(try store.save(draft)) { error in
            guard case CircuitSaveError.emptyName = error else {
                return XCTFail("Expected emptyName, got \(error)")
            }
        }

        draft.name = " Morning "
        let id = try store.save(draft)
        let saved = try XCTUnwrap(try context.fetch(FetchDescriptor<Circuit>()).first { $0.uuid == id })
        XCTAssertEqual(saved.name, "Morning")
        XCTAssertEqual(saved.rounds, 3)
        XCTAssertEqual(saved.restBetweenRounds, 60)
        XCTAssertEqual(saved.orderedSteps.map(\.sortOrder), [0])
        XCTAssertEqual(saved.orderedSteps.first?.targetReps, 12)
        XCTAssertEqual(saved.orderedSteps.first?.countsPerSide, true)
        XCTAssertEqual(saved.orderedSteps.first?.exercise?.uuid, swing.uuid)
    }

    @MainActor
    func testEditingHomeCircuitWaitsUntilSave() throws {
        let context = try makeContext()
        try SeedService.seedIfNeeded(in: context)
        let home = try XCTUnwrap(try context.fetch(FetchDescriptor<Circuit>()).first { $0.name == "Home Circuit" })
        var draft = CircuitDraft(circuit: home)
        draft.name = "Changed"
        draft.rounds = 8
        XCTAssertEqual(home.name, "Home Circuit")
        XCTAssertEqual(home.rounds, 3)

        _ = try SwiftDataCircuitStore(context: context).save(draft)
        XCTAssertEqual(home.name, "Changed")
        XCTAssertEqual(home.rounds, 8)
        XCTAssertEqual(home.orderedSteps.count, 5)
    }

    @MainActor
    func testDuplicateDeepCopiesStepsAndDeleteKeepsLogs() throws {
        let context = try makeContext()
        try SeedService.seedIfNeeded(in: context)
        let home = try XCTUnwrap(try context.fetch(FetchDescriptor<Circuit>()).first { $0.name == "Home Circuit" })
        let store = SwiftDataCircuitStore(context: context)
        let logs = SwiftDataWorkoutLogStore(context: context)
        _ = try logs.record(WorkoutLogDraft(
            circuitID: home.uuid,
            circuitName: home.name,
            performedAt: Date(timeIntervalSince1970: 1_700),
            roundsCompleted: 1,
            durationSeconds: 60,
            bellWeight: BellWeight(value: 16, unit: .kilograms),
            results: []
        ))
        if let log = try context.fetch(FetchDescriptor<WorkoutLog>()).first {
            log.circuit = home
            try context.save()
        }

        let copy = try store.duplicate(home)
        XCTAssertEqual(copy.name, "Copy of Home Circuit")
        XCTAssertFalse(copy.isSeeded)
        XCTAssertEqual(
            copy.orderedSteps.map { $0.exercise?.name },
            home.orderedSteps.map { $0.exercise?.name }
        )
        XCTAssertEqual(copy.orderedSteps.map(\.targetReps), home.orderedSteps.map(\.targetReps))
        XCTAssertEqual(copy.orderedSteps.map(\.sortOrder), home.orderedSteps.map(\.sortOrder))
        XCTAssertEqual(
            copy.orderedSteps.map(\.resolvedCountsPerSide),
            home.orderedSteps.map(\.resolvedCountsPerSide)
        )
        XCTAssertNotEqual(Set(copy.steps.map(\.uuid)), Set(home.steps.map(\.uuid)))

        let copiedStep = try XCTUnwrap(copy.orderedSteps.first)
        let originalStep = try XCTUnwrap(home.orderedSteps.first)
        copiedStep.targetReps = 4
        XCTAssertEqual(originalStep.targetReps, 10)

        let exerciseCount = try context.fetch(FetchDescriptor<Exercise>()).count
        try store.delete(home)
        let remainingLogs = try context.fetch(FetchDescriptor<WorkoutLog>())
        XCTAssertEqual(remainingLogs.count, 1)
        XCTAssertNil(remainingLogs[0].circuit)
        XCTAssertEqual(remainingLogs[0].circuitName, "Home Circuit")
        XCTAssertEqual(try context.fetch(FetchDescriptor<Exercise>()).count, exerciseCount)
        XCTAssertNotNil(try context.fetch(FetchDescriptor<Circuit>()).first { $0.uuid == copy.uuid })
    }

    @MainActor
    func testCustomExerciseRejectsDuplicateNameAndBadURL() throws {
        let context = try makeContext()
        try SeedService.seedIfNeeded(in: context)
        let store = SwiftDataExerciseStore(context: context)

        XCTAssertThrowsError(try store.create(ExerciseDraft(
            name: " halo ",
            movementType: .armPressRow,
            isUnilateral: true,
            referenceVideoURL: "https://example.com/form"
        ))) { error in
            guard case ExerciseStoreError.duplicateName(let name) = error else {
                return XCTFail("Expected duplicateName, got \(error)")
            }
            XCTAssertEqual(name, "halo")
        }

        XCTAssertThrowsError(try store.create(ExerciseDraft(
            name: "My Move",
            movementType: .fullBody,
            isUnilateral: false,
            referenceVideoURL: "javascript:alert(1)"
        ))) { error in
            guard case ReferenceLink.Problem.invalid = error else {
                return XCTFail("Expected an invalid link, got \(error)")
            }
        }

        let created = try store.create(ExerciseDraft(
            name: " My Move ",
            movementType: .fullBody,
            isUnilateral: true,
            referenceVideoURL: " https://instagram.com/reel/abc "
        ))
        XCTAssertEqual(created.name, "My Move")
        let storedLink = try XCTUnwrap(ReferenceLink.url(from: created.referenceVideoURL))
        XCTAssertEqual(storedLink.scheme, "https")
        XCTAssertEqual(storedLink.host, "instagram.com")
        XCTAssertTrue(created.isCustom)
    }

    @MainActor
    func testDetailSettingsSaveRoundsAndRestForThePlayer() throws {
        let context = try makeContext()
        try SeedService.seedIfNeeded(in: context)
        let home = try XCTUnwrap(try context.fetch(FetchDescriptor<Circuit>()).first { $0.name == "Home Circuit" })
        XCTAssertEqual(home.rounds, 3)
        XCTAssertEqual(home.restBetweenRounds, 60)

        let store = SwiftDataCircuitStore(context: context)
        try store.updateSessionSettings(home, rounds: 5, restBetweenRounds: 45)
        XCTAssertEqual(home.rounds, 5)
        XCTAssertEqual(home.restBetweenRounds, 45)

        let reloaded = try XCTUnwrap(try context.fetch(FetchDescriptor<Circuit>()).first { $0.uuid == home.uuid })
        XCTAssertEqual(reloaded.rounds, 5)
        XCTAssertEqual(reloaded.restBetweenRounds, 45)
        let plan = WorkoutPlan.make(circuit: reloaded) { _ in nil }
        XCTAssertEqual(plan.rounds, 5)
        XCTAssertEqual(plan.restSeconds, 45)

        try store.updateSessionSettings(home, rounds: 99, restBetweenRounds: -10)
        XCTAssertEqual(home.rounds, 10)
        XCTAssertEqual(home.restBetweenRounds, 0)
    }
}
