import SwiftData
import XCTest
@testable import oneBell

final class SeedLibraryTests: XCTestCase {
    func testSeedInsertsLibraryAndSampleCircuit() async throws {
        try await ModelTestSupport.withContext { context in
            try SeedLibrary.seedIfNeeded(in: context)

            let exercises = try context.fetch(FetchDescriptor<Exercise>())
            XCTAssertEqual(exercises.count, ExerciseCatalog.all.count)
            XCTAssertTrue(exercises.allSatisfy { $0.isCustom == false })

            let circuit = try XCTUnwrap(
                try ModelLookup.circuit(catalogID: SampleCircuits.floorFive.id, in: context)
            )
            XCTAssertEqual(circuit.name, "Floor Five")
            XCTAssertEqual(circuit.rounds, 3)
            XCTAssertEqual(circuit.restBetweenRounds, 60)
            XCTAssertFalse(circuit.isCustom)
            XCTAssertEqual(circuit.orderedSteps.map(\.position), [0, 1, 2, 3, 4])
            XCTAssertEqual(circuit.orderedSteps.map(\.targetReps), [10, 10, 10, 10, 10])

            var ids: [String] = []
            var flags: [Bool] = []
            for step in circuit.orderedSteps {
                let exercise = try XCTUnwrap(step.exercise)
                ids.append(exercise.catalogID)
                flags.append(exercise.isUnilateral)
            }
            XCTAssertEqual(ids, SampleCircuits.floorFive.steps.map(\.exerciseCatalogID))
            XCTAssertEqual(flags, [true, false, true, false, true])
        }
    }

    func testSecondSeedDoesNotDuplicateOrClobber() async throws {
        try await ModelTestSupport.withContext { context in
            try SeedLibrary.seedIfNeeded(in: context)

            let circuit = try XCTUnwrap(
                try ModelLookup.circuit(catalogID: SampleCircuits.floorFive.id, in: context)
            )
            circuit.name = "Renamed"
            let exercise = try XCTUnwrap(try ModelLookup.exercise(catalogID: "kb.halo", in: context))
            exercise.notes = "Edited"
            try context.save()

            try SeedLibrary.seedIfNeeded(in: context)

            XCTAssertEqual(circuit.name, "Renamed")
            XCTAssertEqual(exercise.notes, "Edited")
            XCTAssertEqual(try context.fetch(FetchDescriptor<Exercise>()).count, ExerciseCatalog.all.count)
            XCTAssertEqual(try context.fetch(FetchDescriptor<Circuit>()).count, SampleCircuits.all.count)
            XCTAssertEqual(try context.fetch(FetchDescriptor<CircuitExercise>()).count, SampleCircuits.floorFive.steps.count)
        }
    }

    func testCustomExerciseKeepsVideoURLAndSurvivesSeed() async throws {
        try await ModelTestSupport.withContext { context in
            let link = "https://www.instagram.com/reel/example"
            let custom = Exercise(
                name: "My Move",
                movementType: .fullBody,
                isUnilateral: true,
                notes: "Slow.",
                referenceVideoURL: link
            )
            context.insert(custom)
            try context.save()

            try SeedLibrary.seedIfNeeded(in: context)

            let stored = try XCTUnwrap(try ModelLookup.exercise(catalogID: custom.catalogID, in: context))
            XCTAssertTrue(stored.isCustom)
            XCTAssertEqual(stored.notes, "Slow.")
            XCTAssertEqual(stored.referenceVideo?.absoluteString, link)
            XCTAssertEqual(
                try context.fetch(FetchDescriptor<Exercise>()).count,
                ExerciseCatalog.all.count + 1
            )
        }
    }

    func testBuilderInsertsACustomCircuitFromADraft() async throws {
        try await ModelTestSupport.withContext { context in
            try SeedLibrary.seedIfNeeded(in: context)

            let draft = CircuitDraft(
                id: "circuit.custom-test",
                name: "Two Moves",
                rounds: 2,
                restBetweenRounds: 45,
                notes: nil,
                steps: [
                    CircuitDraft.Step(exerciseCatalogID: "kb.goblet-squat", targetReps: 8),
                    CircuitDraft.Step(exerciseCatalogID: "kb.two-hand-swing", targetReps: 15),
                ]
            )
            let circuit = try CircuitBuilder.insert(draft, isCustom: true, in: context)
            try context.save()

            XCTAssertTrue(circuit.isCustom)
            XCTAssertEqual(circuit.orderedSteps.map(\.targetReps), [8, 15])
            XCTAssertEqual(circuit.orderedSteps.map { $0.exercise?.name }, ["Goblet Squat", "Two-Hand Swing"])

            XCTAssertThrowsError(try CircuitBuilder.insert(draft, isCustom: true, in: context)) { error in
                XCTAssertEqual(
                    error as? CircuitBuilderError,
                    .duplicateCatalogID(catalogID: draft.id)
                )
            }
        }
    }

    func testBuilderRejectsUnknownExercises() async throws {
        try await ModelTestSupport.withContext { context in
            try SeedLibrary.seedIfNeeded(in: context)
            let draft = CircuitDraft(
                id: "circuit.missing",
                name: "Missing",
                rounds: 1,
                restBetweenRounds: 30,
                notes: nil,
                steps: [CircuitDraft.Step(exerciseCatalogID: "kb.not-a-move", targetReps: 10)]
            )
            XCTAssertThrowsError(try CircuitBuilder.insert(draft, isCustom: true, in: context)) { error in
                XCTAssertEqual(
                    error as? CircuitBuilderError,
                    .unknownExercise(catalogID: "kb.not-a-move")
                )
            }
            XCTAssertNil(try ModelLookup.circuit(catalogID: draft.id, in: context))
        }
    }

}
