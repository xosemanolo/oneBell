import XCTest
@testable import oneBell

final class FormattingTests: XCTestCase {
    func testBellWeightKeepsTheLoggedUnit() {
        XCTAssertEqual(BellWeight(value: 16, unit: .kilograms).formatted, "16 kg")
        XCTAssertEqual(BellWeight(value: 17.5, unit: .kilograms).formatted, "17.5 kg")
        XCTAssertEqual(BellWeight(value: 53, unit: .pounds).formatted, "53 lb")
    }

    func testRepsAndDurationLabels() {
        XCTAssertEqual(RepsFormat.label(reps: 10, isUnilateral: true), "10/side")
        XCTAssertEqual(RepsFormat.label(reps: 10, isUnilateral: false), "10")
        XCTAssertEqual(DurationFormat.clock(45), "45 sec")
        XCTAssertEqual(DurationFormat.clock(60), "1 min")
        XCTAssertEqual(DurationFormat.clock(90), "1 min 30 sec")
        XCTAssertEqual(DurationFormat.clock(30 * 60), "30 min")
    }

    func testSeedIdentifiersAreStable() {
        XCTAssertEqual(
            UUID.seed("C1EC0011", 1).uuidString,
            "C1EC0011-0000-4000-8000-000000000001"
        )
        XCTAssertEqual(
            UUID.seed("E1E0C15E", 37).uuidString,
            "E1E0C15E-0000-4000-8000-000000000025"
        )
    }
}
