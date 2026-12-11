import UIKit
import XCTest
@testable import oneBell

final class ThemeTests: XCTestCase {
    func testHexColorsMatchThePalette() {
        let primary = RGBComponents(hex: 0x1E5EFF)
        XCTAssertEqual(primary.red, 30.0 / 255, accuracy: 0.0001)
        XCTAssertEqual(primary.green, 94.0 / 255, accuracy: 0.0001)
        XCTAssertEqual(primary.blue, 1, accuracy: 0.0001)
        XCTAssertEqual(primary.alpha, 1, accuracy: 0.0001)

        let navy = RGBComponents(hex: 0x0B1F44)
        XCTAssertEqual(navy.red, 11.0 / 255, accuracy: 0.0001)
        XCTAssertEqual(navy.green, 31.0 / 255, accuracy: 0.0001)
        XCTAssertEqual(navy.blue, 68.0 / 255, accuracy: 0.0001)

        let tint = RGBComponents(hex: 0xE8F0FF, alpha: 0.5)
        XCTAssertEqual(tint.red, 232.0 / 255, accuracy: 0.0001)
        XCTAssertEqual(tint.green, 240.0 / 255, accuracy: 0.0001)
        XCTAssertEqual(tint.blue, 1, accuracy: 0.0001)
        XCTAssertEqual(tint.alpha, 0.5, accuracy: 0.0001)
    }

    func testStepperDisablesAtTheEndsAndStepsRestByFifteen() {
        let rounds = StepperBounds(range: CircuitLimits.rounds, increment: 1)
        XCTAssertFalse(rounds.canDecrease(1))
        XCTAssertTrue(rounds.canIncrease(1))
        XCTAssertEqual(rounds.increased(1), 2)
        XCTAssertFalse(rounds.canIncrease(10))
        XCTAssertEqual(rounds.increased(10), 10)
        XCTAssertEqual(rounds.decreased(3), 2)

        let rest = StepperBounds(range: CircuitLimits.restSeconds, increment: CircuitLimits.restStep)
        XCTAssertFalse(rest.canDecrease(0))
        XCTAssertEqual(rest.decreased(0), 0)
        XCTAssertEqual(rest.decreased(60), 45)
        XCTAssertEqual(rest.increased(60), 75)
        XCTAssertEqual(rest.increased(290), 300)
        XCTAssertFalse(rest.canIncrease(300))
        XCTAssertEqual(rest.increased(300), 300)

        let reps = StepperBounds(range: StepLimits.reps, increment: 1)
        XCTAssertFalse(reps.canDecrease(1))
        XCTAssertFalse(reps.canIncrease(50))
        XCTAssertEqual(reps.increased(49), 50)
        XCTAssertEqual(reps.clamped(0), 1)
        XCTAssertEqual(reps.clamped(80), 50)
    }

    func testTypeScaleAndMotionTokens() {
        XCTAssertEqual(OneBellMetrics.heroSize, 34)
        XCTAssertEqual(OneBellMetrics.sectionSize, 22)
        XCTAssertEqual(OneBellMetrics.cardTitleSize, 17)
        XCTAssertEqual(OneBellMetrics.overlineSize, 12)
        XCTAssertEqual(OneBellMetrics.heroTrackingEm, -0.02)
        XCTAssertEqual(OneBellMetrics.overlineTrackingEm, 0.08)
        XCTAssertEqual(OneBellFont.heroTracking, -0.68, accuracy: 0.0001)
        XCTAssertEqual(OneBellFont.overlineTracking, 0.96, accuracy: 0.0001)
        XCTAssertEqual(OneBellMetrics.cardRadius, 16)
        XCTAssertEqual(OneBellMetrics.buttonRadius, 12)
        XCTAssertEqual(OneBellMetrics.heroRadius, 20)
        XCTAssertEqual(OneBellMetrics.heroPadding, 24)
        XCTAssertEqual(OneBellMetrics.iconTileSize, 40)
        XCTAssertEqual(OneBellMetrics.iconTileRadius, 12)
        XCTAssertEqual(OneBellMetrics.featuredStrip, 4)
        XCTAssertEqual(OneBellMetrics.appearOffset, 8)
        XCTAssertEqual(OneBellMetrics.appearStagger, 0.05)
        XCTAssertEqual(OneBellMetrics.pressScale, 0.98)
        XCTAssertEqual(OneBellMetrics.pressDuration, 0.15)
        XCTAssertEqual(OneBellFont.bundledFaces, [
            "PlusJakartaSans-SemiBold",
            "PlusJakartaSans-Bold",
            "PlusJakartaSans-ExtraBold",
        ])
    }

    func testBundledHeadingFontsResolve() {
        for name in OneBellFont.bundledFaces {
            XCTAssertNotNil(UIFont(name: name, size: 17), "Expected \(name) to be registered via UIAppFonts")
        }
    }

    func testFeaturedCircuitUsesTheNewestLogThatStillExists() {
        let home = UUID()
        let other = UUID()
        let deleted = UUID()
        XCTAssertEqual(
            FeaturedCircuit.id(recentIDs: [deleted, home], availableIDs: [other, home]),
            home
        )
        XCTAssertEqual(
            FeaturedCircuit.id(recentIDs: [deleted], availableIDs: [other, home]),
            other
        )
        XCTAssertNil(FeaturedCircuit.id(recentIDs: [], availableIDs: []))
    }

    func testRestAccessibilityPhrases() {
        XCTAssertEqual(DurationFormat.restAccessibility(60), "1 minute rest")
        XCTAssertEqual(DurationFormat.restAccessibility(0), "0 seconds rest")
        XCTAssertEqual(DurationFormat.restAccessibility(75), "1 minute 15 seconds rest")
        XCTAssertEqual(DurationFormat.roundsAccessibility(1), "1 round")
        XCTAssertEqual(DurationFormat.roundsAccessibility(3), "3 rounds")
    }
}
