import XCTest
@testable import oneBell

final class ServiceSeamTests: XCTestCase {
    func testStubsStayOnTheFreeLocalTier() async {
        let dependencies = AppDependencies()

        let tier = await dependencies.subscriptions.currentTier()
        XCTAssertEqual(tier, .free)
        XCTAssertEqual(dependencies.subscriptions.monthlyProduct, PlusOffer.monthly)
        XCTAssertEqual(PlusOffer.monthly.displayPrice, "$9.99")
        XCTAssertEqual(PlusOffer.monthly.id, "com.example.onebell.plus.monthly")

        let health = await dependencies.health.authorizationState()
        XCTAssertEqual(health, .unavailable)

        let request = CircuitGenerationRequest(
            rounds: 3,
            targetMinutes: 30,
            movementTypes: MovementType.allCases,
            bells: [BellWeight(value: 16, unit: .kilograms)]
        )
        await assertNotImplemented(feature: "Circuit generator") {
            _ = try await dependencies.generator.generate(request)
        }
        await assertNotImplemented(feature: "StoreKit") {
            try await dependencies.subscriptions.purchaseMonthly()
        }
        await assertNotImplemented(feature: "HealthKit") {
            try await dependencies.health.requestAuthorization()
        }
        await assertNotImplemented(feature: "Remote sync") {
            try await dependencies.sync.push(logs: [])
        }
    }

    private func assertNotImplemented(
        feature: String,
        operation: () async throws -> Void
    ) async {
        do {
            try await operation()
            XCTFail("Expected \(feature) to be unavailable")
        } catch ServiceUnavailable.notImplemented(let thrown) {
            XCTAssertEqual(thrown, feature)
        } catch {
            XCTFail("Unexpected error \(error)")
        }
    }
}
