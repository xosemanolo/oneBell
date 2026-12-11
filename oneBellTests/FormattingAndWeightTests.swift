import XCTest
@testable import oneBell

final class FormattingAndWeightTests: XCTestCase {
    func testKilogramsStayKilograms() {
        let weight = BellWeight(value: 24, unit: .kilograms)
        XCTAssertEqual(weight.kilograms, 24, accuracy: 0.000_001)
        XCTAssertEqual(weight.displayText, "24 kg")
    }

    func testPoundsConvertWithTheInternationalPound() {
        let weight = BellWeight(value: 53, unit: .pounds)
        XCTAssertEqual(weight.kilograms, 53 * BellWeight.kilogramsPerPound, accuracy: 0.000_001)
        XCTAssertEqual(weight.displayText, "53 lb")
    }

    func testTenthsDisplay() {
        let weight = BellWeight(value: 17.5, unit: .pounds)
        XCTAssertEqual(weight.displayText, "17.5 lb")
    }

    func testConversionRoundTrips() {
        let original = BellWeight(value: 24, unit: .kilograms)
        let pounds = original.converted(to: .pounds)
        let back = pounds.converted(to: .kilograms)
        XCTAssertEqual(pounds.unit, .pounds)
        XCTAssertEqual(back.kilograms, 24, accuracy: 0.000_001)
    }

    func testRepsAndRoundsLabels() {
        XCTAssertEqual(WorkoutFormat.reps(10, perSide: true), "10/side")
        XCTAssertEqual(WorkoutFormat.reps(10, perSide: false), "10")
        XCTAssertEqual(WorkoutFormat.rounds(1), "1 round")
        XCTAssertEqual(WorkoutFormat.rounds(3), "3 rounds")
    }

    func testRestAndDurationLabels() {
        XCTAssertEqual(WorkoutFormat.restBetweenRounds(60), "1 min between rounds")
        XCTAssertEqual(WorkoutFormat.restBetweenRounds(90), "90 sec between rounds")
        XCTAssertEqual(WorkoutFormat.restBetweenRounds(120), "2 min between rounds")
        XCTAssertEqual(WorkoutFormat.duration(45), "45 sec")
        XCTAssertEqual(WorkoutFormat.duration(60), "1 min")
        XCTAssertEqual(WorkoutFormat.duration(90), "1 min 30 sec")
        XCTAssertEqual(WorkoutFormat.duration(1800), "30 min")
    }

    func testSnapshotUsesKilograms() {
        let log = WorkoutLog(
            performedAt: Date(timeIntervalSince1970: 1_700_000_000),
            circuitCatalogID: "circuit.floor-five",
            circuitName: "Floor Five",
            bellWeight: BellWeight(value: 53, unit: .pounds),
            roundsCompleted: 3,
            roundsPlanned: 3,
            duration: 1800
        )
        let snapshot = log.makeSnapshot()
        XCTAssertEqual(snapshot.circuitName, "Floor Five")
        XCTAssertEqual(snapshot.bellWeightKilograms, 53 * BellWeight.kilogramsPerPound, accuracy: 0.000_001)
        XCTAssertEqual(snapshot.roundsCompleted, 3)
        XCTAssertEqual(snapshot.duration, 1800)
        XCTAssertEqual(snapshot.id, log.id)
    }
}
