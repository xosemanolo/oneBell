import XCTest
@testable import oneBell

final class LibraryTests: XCTestCase {
    func testStarterLibraryCoversTheCommonKettlebellMoves() {
        XCTAssertEqual(
            ExerciseLibrary.all.count,
            ExerciseLibrary.hipHinge.count
                + ExerciseLibrary.squat.count
                + ExerciseLibrary.arm.count
                + ExerciseLibrary.fullBody.count
        )
        XCTAssertGreaterThanOrEqual(ExerciseLibrary.all.count, 30)

        let names = ExerciseLibrary.all.map { $0.name.lowercased() }
        let required = [
            "get-up",
            "halo",
            "windmill",
            "swing",
            "goblet squat",
            "clean",
            "press",
            "snatch",
            "row",
            "corkscrew",
            "thruster",
            "prisoner",
            "swing squat",
        ]
        for fragment in required {
            XCTAssertTrue(
                names.contains { $0.contains(fragment) },
                "Missing a move matching \"\(fragment)\""
            )
        }
    }

    func testLibraryIdentitiesAndPatternsAreConsistent() throws {
        let names = ExerciseLibrary.all.map(\.name)
        XCTAssertEqual(Set(names).count, names.count)
        let keys = names.map { ExerciseName.key($0) }
        XCTAssertEqual(Set(keys).count, keys.count, "Library names must stay unique even when case and surrounding whitespace are ignored.")

        let ids = ExerciseLibrary.all.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count)

        XCTAssertEqual(Set(ExerciseLibrary.all.map(\.movementType)), Set(MovementType.allCases))
        XCTAssertTrue(ExerciseLibrary.hipHinge.allSatisfy { $0.movementType == .hipHingeSwing })
        XCTAssertTrue(ExerciseLibrary.squat.allSatisfy { $0.movementType == .squatThruster })
        XCTAssertTrue(ExerciseLibrary.arm.allSatisfy { $0.movementType == .armPressRow })
        XCTAssertTrue(ExerciseLibrary.fullBody.allSatisfy { $0.movementType == .fullBody })
        XCTAssertTrue(ExerciseLibrary.all.allSatisfy { $0.referenceVideoURL == nil })

        XCTAssertEqual(try XCTUnwrap(ExerciseLibrary.named("Thruster")).isUnilateral, false)
        XCTAssertEqual(try XCTUnwrap(ExerciseLibrary.named("Single-Arm Thruster")).isUnilateral, true)
        XCTAssertEqual(try XCTUnwrap(ExerciseLibrary.named("Turkish Get-Up")).isUnilateral, true)
        XCTAssertEqual(try XCTUnwrap(ExerciseLibrary.named("Halo")).isUnilateral, true)
        XCTAssertEqual(try XCTUnwrap(ExerciseLibrary.named("Goblet Squat")).isUnilateral, false)
    }

    func testHomeCircuitMatchesTheOwnersSession() throws {
        let circuit = SampleCircuits.home
        XCTAssertEqual(circuit.id, UUID.seed("C1EC0011", 1))
        XCTAssertEqual(circuit.name, "Home Circuit")
        XCTAssertEqual(circuit.rounds, 3)
        XCTAssertEqual(circuit.restBetweenRounds, 60)

        let expected: [(name: String, reps: Int, unilateral: Bool)] = [
            ("Corkscrew", 10, true),
            ("Thruster", 10, false),
            ("Row, Rotate, High Pull, Rotate", 10, true),
            ("Clean to Prisoner Squat", 10, false),
            ("Single-Arm Swing Squat", 10, true),
        ]
        XCTAssertEqual(circuit.steps.count, expected.count)

        for (step, want) in zip(circuit.steps, expected) {
            XCTAssertEqual(step.exerciseName, want.name)
            XCTAssertEqual(step.targetReps, want.reps)
            let seed = try XCTUnwrap(ExerciseLibrary.named(step.exerciseName))
            XCTAssertEqual(seed.isUnilateral, want.unilateral)
            XCTAssertEqual(RepsFormat.label(reps: step.targetReps, isUnilateral: seed.isUnilateral), want.unilateral ? "10/side" : "10")
            XCTAssertFalse(seed.notes?.isEmpty ?? true)
        }
    }
}
