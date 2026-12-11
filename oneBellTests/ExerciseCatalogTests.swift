import XCTest
@testable import oneBell

final class ExerciseCatalogTests: XCTestCase {
    func testCatalogIDsAreUnique() {
        let ids = ExerciseCatalog.all.map(\.catalogID)
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertFalse(ids.isEmpty)
    }

    func testCatalogCoversEveryMovementType() {
        let used = Set(ExerciseCatalog.all.map(\.movementType))
        XCTAssertEqual(used, Set(MovementType.allCases))
        XCTAssertEqual(
            MovementType.allCases.map(\.title).sorted(),
            ["Arm / Press-Row", "Full Body", "Hip Hinge / Swing", "Squat / Thruster"]
        )
    }

    func testStarterVocabulary() {
        let names = ExerciseCatalog.all.map { $0.name.lowercased() }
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
            "prisoner squat",
            "swing squat",
        ]
        for phrase in required {
            XCTAssertTrue(names.contains { $0.contains(phrase) }, "Missing \(phrase)")
        }
    }

    func testFloorFiveMatchesTheOwnersRoutine() {
        let circuit = SampleCircuits.floorFive
        XCTAssertEqual(circuit.rounds, 3)
        XCTAssertEqual(circuit.restBetweenRounds, 60)
        XCTAssertEqual(
            circuit.steps.map(\.exerciseCatalogID),
            [
                "kb.corkscrew",
                "kb.thruster",
                "kb.row-rotate-high-pull",
                "kb.clean-to-prisoner-squat",
                "kb.single-arm-swing-squat",
            ]
        )
        XCTAssertEqual(circuit.steps.map(\.targetReps), [10, 10, 10, 10, 10])

        let names = circuit.steps.map { ExerciseCatalog.exercise(catalogID: $0.exerciseCatalogID)?.name }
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

        let unilateral = circuit.steps.map { ExerciseCatalog.exercise(catalogID: $0.exerciseCatalogID)?.isUnilateral }
        XCTAssertEqual(unilateral, [true, false, true, false, true])
    }

    func testEverySampleStepResolves() {
        for circuit in SampleCircuits.all {
            XCTAssertFalse(circuit.steps.isEmpty)
            for step in circuit.steps {
                XCTAssertNotNil(ExerciseCatalog.exercise(catalogID: step.exerciseCatalogID))
                XCTAssertGreaterThan(step.targetReps, 0)
            }
        }
    }
}
