import SwiftData
import XCTest
@testable import oneBell

final class WorkoutLogTests: XCTestCase {
    func testRecordSnapshotsTheCircuit() async throws {
        try await ModelTestSupport.withContext { context in
            try SeedLibrary.seedIfNeeded(in: context)
            let circuit = try XCTUnwrap(
                try ModelLookup.circuit(catalogID: SampleCircuits.floorFive.id, in: context)
            )
            let performedAt = Date(timeIntervalSince1970: 1_700_000_000)

            let log = try WorkoutLog.record(
                circuit: circuit,
                bellWeight: BellWeight(value: 24, unit: .kilograms),
                roundsCompleted: 3,
                duration: 30 * 60,
                performedAt: performedAt,
                in: context
            )
            try context.save()

            XCTAssertEqual(log.circuitName, "Floor Five")
            XCTAssertEqual(log.circuitCatalogID, SampleCircuits.floorFive.id)
            XCTAssertEqual(log.circuit?.persistentModelID, circuit.persistentModelID)
            XCTAssertEqual(log.bellWeight.displayText, "24 kg")
            XCTAssertEqual(log.roundsCompleted, 3)
            XCTAssertEqual(log.roundsPlanned, 3)
            XCTAssertEqual(log.duration, 1800)
            XCTAssertEqual(log.performedAt, performedAt)
            XCTAssertEqual(log.orderedResults.map(\.completedReps), [10, 10, 10, 10, 10])
            XCTAssertEqual(log.orderedResults.map(\.targetReps), [10, 10, 10, 10, 10])
            XCTAssertEqual(log.orderedResults.map(\.isUnilateral), [true, false, true, false, true])
            XCTAssertEqual(
                log.orderedResults.map(\.exerciseName),
                [
                    "Corkscrew",
                    "Thruster",
                    "Row, Rotate, High Pull, Rotate",
                    "Clean to Prisoner Squat",
                    "Single-Arm Swing Squat",
                ]
            )
            XCTAssertEqual(log.makeSnapshot().bellWeightKilograms, 24, accuracy: 0.000_001)
        }
    }

    func testRecordStoresPartialReps() async throws {
        try await ModelTestSupport.withContext { context in
            try SeedLibrary.seedIfNeeded(in: context)
            let circuit = try XCTUnwrap(
                try ModelLookup.circuit(catalogID: SampleCircuits.floorFive.id, in: context)
            )
            let log = try WorkoutLog.record(
                circuit: circuit,
                bellWeight: BellWeight(value: 16, unit: .kilograms),
                roundsCompleted: 2,
                duration: 20 * 60,
                completedReps: [10, 10, 8, 10, 10],
                in: context
            )
            try context.save()
            XCTAssertEqual(log.roundsCompleted, 2)
            XCTAssertEqual(log.orderedResults.map(\.completedReps), [10, 10, 8, 10, 10])
        }
    }

    func testRecordRejectsAMismatchedRepCount() async throws {
        try await ModelTestSupport.withContext { context in
            try SeedLibrary.seedIfNeeded(in: context)
            let circuit = try XCTUnwrap(
                try ModelLookup.circuit(catalogID: SampleCircuits.floorFive.id, in: context)
            )
            XCTAssertThrowsError(
                try WorkoutLog.record(
                    circuit: circuit,
                    bellWeight: BellWeight(value: 16, unit: .kilograms),
                    roundsCompleted: 1,
                    duration: 60,
                    completedReps: [10],
                    in: context
                )
            ) { error in
                XCTAssertEqual(error as? WorkoutLogError, .repCountMismatch(expected: 5, actual: 1))
            }
            XCTAssertTrue(try context.fetch(FetchDescriptor<WorkoutLog>()).isEmpty)
        }
    }

    func testDeletingTheCircuitKeepsTheLogAndTheExercises() async throws {
        try await ModelTestSupport.withContext { context in
            try SeedLibrary.seedIfNeeded(in: context)
            let circuit = try XCTUnwrap(
                try ModelLookup.circuit(catalogID: SampleCircuits.floorFive.id, in: context)
            )
            let log = try WorkoutLog.record(
                circuit: circuit,
                bellWeight: BellWeight(value: 24, unit: .kilograms),
                roundsCompleted: 3,
                duration: 1800,
                in: context
            )
            try context.save()

            context.delete(circuit)
            try context.save()

            XCTAssertNil(log.circuit)
            XCTAssertEqual(log.circuitName, "Floor Five")
            XCTAssertEqual(log.orderedResults.count, 5)
            XCTAssertEqual(try context.fetch(FetchDescriptor<Exercise>()).count, ExerciseCatalog.all.count)
            XCTAssertTrue(try context.fetch(FetchDescriptor<CircuitExercise>()).isEmpty)
            XCTAssertEqual(try context.fetch(FetchDescriptor<WorkoutLog>()).count, 1)
        }
    }

}
