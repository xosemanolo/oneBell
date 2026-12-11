import HealthKit
import SwiftData
import XCTest
@testable import oneBell

final class FakeHealthKitService: HealthKitService, @unchecked Sendable {
    var availabilityResult: HealthAvailability = .available
    var state: HealthAuthorizationState = .authorized
    var bodyMass: Double? = 80
    var heart: HeartRateSummary?
    private(set) var saved: [HealthWorkoutDraft] = []
    private(set) var authorizationRequests = 0
    var workoutID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
    var saveError: Error?

    func availability() async -> HealthAvailability { availabilityResult }

    func authorizationState() async -> HealthAuthorizationState { state }

    func requestAuthorization() async -> HealthAuthorizationState {
        authorizationRequests += 1
        if state == .notDetermined {
            state = .authorized
        }
        return state
    }

    func latestBodyMassKilograms() async -> Double? { bodyMass }

    func saveEstimatedWorkout(_ draft: HealthWorkoutDraft) async throws -> UUID {
        if let saveError { throw saveError }
        saved.append(draft)
        return workoutID
    }

    func heartRate(from start: Date, to end: Date) async -> HeartRateSummary? { heart }
}

final class HealthKitTests: XCTestCase {
    func testCalorieMathUsesActiveHoursAndFallsBackToEightyKilograms() {
        XCTAssertEqual(EnergyEstimate.met, 6)
        XCTAssertEqual(EnergyEstimate.defaultBodyMassKilograms, 80)
        XCTAssertEqual(
            EnergyEstimate.kilocalories(activeSeconds: 1800, bodyMassKilograms: 80),
            240,
            accuracy: 0.001
        )
        XCTAssertEqual(
            EnergyEstimate.kilocalories(activeSeconds: 3600, bodyMassKilograms: 70),
            420,
            accuracy: 0.001
        )
        XCTAssertEqual(
            EnergyEstimate.kilocalories(activeSeconds: 3600, bodyMassKilograms: 0),
            480,
            accuracy: 0.001
        )
        XCTAssertEqual(EnergyEstimate.resolvedBodyMass(kilograms: nil), 80)
        XCTAssertEqual(HealthSummaryCopy.energy(160), "~160 kcal est.")
        XCTAssertEqual(HealthSummaryCopy.energy(160.6), "~161 kcal est.")
        XCTAssertEqual(HealthSummaryCopy.heartRate(average: 128.4, max: 156.2), "128 avg · 156 max")
    }

    func testMetadataMarksTheEnergyAsEstimated() {
        let metadata = HealthWorkoutMetadata.make(circuitName: "Home Circuit", roundsCompleted: 3)
        XCTAssertEqual(metadata.brandName, "oneBell")
        XCTAssertEqual(metadata.circuitName, "Home Circuit")
        XCTAssertEqual(metadata.roundsCompleted, 3)
        XCTAssertTrue(metadata.energyIsEstimated)
        XCTAssertEqual(HealthMetadata.brandKey, HKMetadataKeyWorkoutBrandName)
        XCTAssertEqual(HealthMetadata.circuitNameKey, "com.example.onebell.circuitName")
        XCTAssertEqual(HealthMetadata.roundsKey, "com.example.onebell.rounds")
        XCTAssertEqual(HealthMetadata.energyEstimatedKey, "com.example.onebell.energyEstimated")

        let configuration = HealthWorkoutConfigurationFactory.make()
        XCTAssertEqual(configuration.activityType, .functionalStrengthTraining)
        XCTAssertEqual(configuration.locationType, .indoor)
    }

    func testSavingPreferenceDefaultsOn() {
        let name = "onebell-health-\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: name) else {
            return XCTFail("Could not open a defaults suite")
        }
        defaults.removePersistentDomain(forName: name)
        let preference = HealthSavingPreference(defaults: defaults)
        XCTAssertTrue(preference.isEnabled)
        preference.isEnabled = false
        XCTAssertFalse(HealthSavingPreference(defaults: defaults).isEnabled)
    }

    @MainActor
    func testPausedTimeIsLeftOutOfTheEstimate() async {
        let start = Date(timeIntervalSince1970: 10_000)
        let (session, clock) = makeSession(start: start)
        clock.now = start.addingTimeInterval(600)
        session.done()
        session.pause()
        clock.now = start.addingTimeInterval(1_800)
        session.resume()
        clock.now = start.addingTimeInterval(2_400)
        session.endEarly()

        let context = session.healthContext(existingHealthWorkoutID: nil)
        XCTAssertEqual(context.activeSeconds, 1_200, accuracy: 0.001)
        XCTAssertEqual(context.endedAt.timeIntervalSince(start), 2_400, accuracy: 0.001)

        let fake = FakeHealthKitService()
        let recorder = PhoneEstimateWorkoutRecorder(health: fake, isSavingEnabled: { true })
        let outcome = await recorder.workoutDidFinish(context)
        guard let draft = fake.saved.first else {
            return XCTFail("Expected one estimated workout")
        }
        XCTAssertEqual(draft.activeSeconds, 1_200, accuracy: 0.001)
        XCTAssertEqual(draft.estimatedKilocalories, 160, accuracy: 0.001)
        XCTAssertEqual(draft.bodyMassKilograms, 80, accuracy: 0.001)
        XCTAssertEqual(draft.metadata.brandName, "oneBell")
        XCTAssertEqual(draft.metadata.circuitName, "Test")
        XCTAssertTrue(draft.metadata.energyIsEstimated)
        XCTAssertEqual(draft.metadata.roundsCompleted, context.roundsCompleted)
        guard case .saved(let saved) = outcome else {
            return XCTFail("Expected a saved workout, got \(outcome)")
        }
        XCTAssertEqual(saved.estimatedKilocalories, 160, accuracy: 0.001)
        XCTAssertNil(saved.averageHeartRateBPM)
        XCTAssertEqual(await recorder.savePath(), .phoneEstimate)
    }

    func testMissingBodyMassUsesEightyKilogramsAndReportsHeartRate() async {
        let fake = FakeHealthKitService()
        fake.bodyMass = nil
        fake.heart = HeartRateSummary(averageBPM: 128.4, maxBPM: 156.2)
        let recorder = PhoneEstimateWorkoutRecorder(health: fake, isSavingEnabled: { true })
        let outcome = await recorder.workoutDidFinish(sampleContext(activeSeconds: 3600))
        XCTAssertEqual(fake.saved.first?.bodyMassKilograms ?? -1, 80, accuracy: 0.001)
        XCTAssertEqual(fake.saved.first?.estimatedKilocalories ?? -1, 480, accuracy: 0.001)
        guard case .saved(let saved) = outcome else {
            return XCTFail("Expected a saved workout")
        }
        XCTAssertEqual(saved.averageHeartRateBPM ?? 0, 128.4, accuracy: 0.001)
        XCTAssertEqual(saved.maxHeartRateBPM ?? 0, 156.2, accuracy: 0.001)
    }

    func testAFailedHealthWriteDoesNotThrow() async {
        let fake = FakeHealthKitService()
        fake.saveError = NSError(domain: "onebell.test", code: 1)
        let recorder = PhoneEstimateWorkoutRecorder(health: fake, isSavingEnabled: { true })
        let outcome = await recorder.workoutDidFinish(sampleContext(activeSeconds: 10))
        guard case .skipped(.failed) = outcome else {
            return XCTFail("Expected a failed skip, got \(outcome)")
        }
    }

    func testStartingAWorkoutDoesNotAskOrSave() async {
        let fake = FakeHealthKitService()
        fake.state = .notDetermined
        let recorder = PhoneEstimateWorkoutRecorder(health: fake, isSavingEnabled: { true })
        await recorder.workoutDidStart(sampleContext(activeSeconds: 10))
        XCTAssertEqual(fake.authorizationRequests, 0)
        XCTAssertTrue(fake.saved.isEmpty)
    }

    func testNotDeterminedAsksOnceThenSaves() async {
        let fake = FakeHealthKitService()
        fake.state = .notDetermined
        let recorder = PhoneEstimateWorkoutRecorder(health: fake, isSavingEnabled: { true })
        let outcome = await recorder.workoutDidFinish(sampleContext(activeSeconds: 60))
        XCTAssertEqual(fake.authorizationRequests, 1)
        XCTAssertEqual(fake.saved.count, 1)
        guard case .saved = outcome else {
            return XCTFail("Expected a save after the prompt")
        }
    }

    func testRepeatedFinishDoesNotSaveTwice() async {
        let fake = FakeHealthKitService()
        let recorder = PhoneEstimateWorkoutRecorder(health: fake, isSavingEnabled: { true })
        let context = sampleContext(activeSeconds: 90)
        async let first = recorder.workoutDidFinish(context)
        async let second = recorder.workoutDidFinish(context)
        let outcomes = await [first, second]
        XCTAssertEqual(fake.saved.count, 1)
        XCTAssertEqual(outcomes.filter {
            if case .saved = $0 { return true }
            return false
        }.count, 1)
        XCTAssertEqual(outcomes.filter {
            if case .skipped(.alreadySaved) = $0 { return true }
            return false
        }.count, 1)

        var duplicate = context
        duplicate.existingHealthWorkoutID = UUID()
        let third = await recorder.workoutDidFinish(duplicate)
        guard case .skipped(.alreadySaved) = third else {
            return XCTFail("Expected the existing id to block another save")
        }
        XCTAssertEqual(fake.saved.count, 1)
    }

    @MainActor
    func testDeniedPermissionStillSavesTheLog() async throws {
        let fake = FakeHealthKitService()
        fake.state = .denied
        let container = try ModelContainerFactory.make(inMemory: true)
        let store = SwiftDataWorkoutLogStore(context: container.mainContext)
        let (session, _) = makeSession(start: Date(timeIntervalSince1970: 5_000))
        session.done()
        session.endEarly()
        let outcome = try await WorkoutSaveCoordinator(
            store: store,
            recorder: PhoneEstimateWorkoutRecorder(health: fake, isSavingEnabled: { true })
        ).save(session: session)

        guard case .skipped(.denied) = outcome else {
            return XCTFail("Expected a denied skip, got \(outcome)")
        }
        XCTAssertTrue(fake.saved.isEmpty)
        XCTAssertEqual(fake.authorizationRequests, 0)
        let logs = try container.mainContext.fetch(FetchDescriptor<WorkoutLog>())
        XCTAssertEqual(logs.count, 1)
        XCTAssertNil(logs.first?.healthWorkoutID)
    }

    @MainActor
    func testPartialSaveWritesActiveTimeAndLinksTheWorkout() async throws {
        let fake = FakeHealthKitService()
        let container = try ModelContainerFactory.make(inMemory: true)
        let store = SwiftDataWorkoutLogStore(context: container.mainContext)
        let start = Date(timeIntervalSince1970: 8_000)
        let (session, clock) = makeSession(start: start)
        clock.now = start.addingTimeInterval(30)
        session.done()
        session.endEarly()

        let outcome = try await WorkoutSaveCoordinator(
            store: store,
            recorder: PhoneEstimateWorkoutRecorder(health: fake, isSavingEnabled: { true })
        ).save(session: session)

        guard case .saved(let saved) = outcome else {
            return XCTFail("Expected a partial save, got \(outcome)")
        }
        XCTAssertEqual(fake.saved.count, 1)
        XCTAssertEqual(fake.saved[0].activeSeconds, 30, accuracy: 0.001)
        XCTAssertEqual(fake.saved[0].metadata.roundsCompleted, 0)
        XCTAssertEqual(fake.saved[0].metadata.circuitName, "Test")
        XCTAssertTrue(fake.saved[0].metadata.energyIsEstimated)
        let logs = try container.mainContext.fetch(FetchDescriptor<WorkoutLog>())
        XCTAssertEqual(logs.count, 1)
        XCTAssertEqual(logs.first?.healthWorkoutID, saved.id)
        XCTAssertEqual(logs.first?.durationSeconds, 30)
    }

    @MainActor
    func testTurningHealthOffStillSavesTheLog() async throws {
        let fake = FakeHealthKitService()
        fake.state = .notDetermined
        let container = try ModelContainerFactory.make(inMemory: true)
        let store = SwiftDataWorkoutLogStore(context: container.mainContext)
        let (session, _) = makeSession(start: Date(timeIntervalSince1970: 9_000))
        session.done()
        session.endEarly()
        let outcome = try await WorkoutSaveCoordinator(
            store: store,
            recorder: PhoneEstimateWorkoutRecorder(health: fake, isSavingEnabled: { false })
        ).save(session: session)

        guard case .skipped(.disabled) = outcome else {
            return XCTFail("Expected the toggle to skip Health, got \(outcome)")
        }
        XCTAssertEqual(fake.authorizationRequests, 0)
        XCTAssertTrue(fake.saved.isEmpty)
        let logs = try container.mainContext.fetch(FetchDescriptor<WorkoutLog>())
        XCTAssertEqual(logs.count, 1)
    }

    @MainActor
    private func makeSession(start: Date) -> (WorkoutSession, ManualClock) {
        let clock = ManualClock(start)
        let plan = WorkoutPlan(
            circuitID: nil,
            circuitName: "Test",
            rounds: 2,
            restSeconds: 60,
            steps: [
                WorkoutPlan.Step(
                    id: UUID(),
                    exerciseID: UUID(),
                    name: "Swing",
                    targetReps: 10,
                    isUnilateral: true,
                    prefilledWeight: BellWeight(value: 16, unit: .kilograms)
                ),
                WorkoutPlan.Step(
                    id: UUID(),
                    exerciseID: UUID(),
                    name: "Squat",
                    targetReps: 8,
                    isUnilateral: false,
                    prefilledWeight: nil
                ),
            ]
        )
        return (WorkoutSession(plan: plan, clock: clock), clock)
    }

    private func sampleContext(activeSeconds: TimeInterval) -> WorkoutRecordContext {
        let start = Date(timeIntervalSince1970: 20_000)
        return WorkoutRecordContext(
            circuitName: "Home Circuit",
            roundsCompleted: 1,
            startedAt: start,
            endedAt: start.addingTimeInterval(activeSeconds),
            activeSeconds: activeSeconds,
            existingHealthWorkoutID: nil
        )
    }
}
