import XCTest
@testable import oneBell

final class WatchMirrorTests: XCTestCase {
    func testMessagesRoundTrip() throws {
        let messages: [WorkoutMirrorMessage] = [
            .currentExercise(name: "Swing", targetReps: 10, round: 1, totalRounds: 3, isPaused: false),
            .round(current: 2, total: 3),
            .rest(remaining: 45, nextRound: 2, totalRounds: 3, isPaused: false),
            .done,
            .pause,
            .resume,
            .end,
            .heartRate(bpm: 142),
            .energy(kilocalories: 86),
            .workoutSaved(id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!),
        ]
        for message in messages {
            let decoded = try WorkoutMirrorMessage.decode(try message.encoded())
            XCTAssertEqual(decoded, message)
        }
    }

    func testDisplayAppliesExerciseRestHeartRateAndEnergy() {
        var display = WatchDisplayState()
        display = display.applying(.currentExercise(name: "Thruster", targetReps: 10, round: 1, totalRounds: 3, isPaused: false))
        XCTAssertEqual(display.exerciseName, "Thruster")
        XCTAssertEqual(display.targetReps, 10)
        XCTAssertEqual(display.round, 1)
        XCTAssertFalse(display.isResting)

        display = display.applying(.rest(remaining: 59, nextRound: 2, totalRounds: 3, isPaused: false))
        XCTAssertTrue(display.isResting)
        XCTAssertEqual(display.restRemaining, 59)
        XCTAssertEqual(display.nextRound, 2)

        display = display.applying(.pause)
        XCTAssertTrue(display.isPaused)
        display = display.applying(.resume)
        XCTAssertFalse(display.isPaused)

        display = display.applying(.heartRate(bpm: 150))
        display = display.applying(.energy(kilocalories: 40))
        XCTAssertEqual(display.heartRateBPM, 150)
        XCTAssertEqual(display.kilocalories, 40)

        display = display.applying(.end)
        XCTAssertTrue(display.didEnd)
    }

    func testDonePauseResumeAndEndAreCommands() {
        XCTAssertEqual(WorkoutMirrorCoordinator.command(for: .done), .done)
        XCTAssertEqual(WorkoutMirrorCoordinator.command(for: .pause), .pause)
        XCTAssertEqual(WorkoutMirrorCoordinator.command(for: .resume), .resume)
        XCTAssertEqual(WorkoutMirrorCoordinator.command(for: .end), .end)
        XCTAssertNil(WorkoutMirrorCoordinator.command(for: .heartRate(bpm: 1)))
        XCTAssertNil(WorkoutMirrorCoordinator.command(for: .energy(kilocalories: 1)))
    }

    func testWatchSessionBlocksThePhoneEstimate() {
        XCTAssertFalse(WorkoutMirrorCoordinator.phoneShouldWriteEstimatedWorkout(watchSessionActive: true))
        XCTAssertTrue(WorkoutMirrorCoordinator.phoneShouldWriteEstimatedWorkout(watchSessionActive: false))
    }

    func testHeartRateAccumulatorKeepsAverageAndMax() {
        var heart = HeartRateAccumulator()
        heart.add(100)
        heart.add(140)
        heart.add(0)
        XCTAssertEqual(heart.average ?? 0, 120, accuracy: 0.001)
        XCTAssertEqual(heart.max ?? 0, 140, accuracy: 0.001)
    }

    func testRealEnergyDropsTheEstimateLabel() {
        XCTAssertEqual(HealthSummaryCopy.energy(86, estimated: false), "86 kcal")
        XCTAssertEqual(HealthSummaryCopy.energy(86, estimated: true), "~86 kcal est.")
    }

    func testActiveWatchDoesNotSaveAPhoneEstimate() async {
        let health = FakeHealthKitService()
        let phone = PhoneEstimateWorkoutRecorder(health: health, isSavingEnabled: { true })
        let mirror = FakeWorkoutMirrorLink()
        mirror.active = true
        mirror.snapshot = WatchHealthSnapshot(
            workoutID: UUID(uuidString: "BBBBBBBB-BBBB-CCCC-DDDD-EEEEEEEEEEEE"),
            kilocalories: 86,
            averageHeartRateBPM: 120,
            maxHeartRateBPM: 150
        )
        let recorder = WatchMirroredWorkoutRecorder(phone: phone, mirror: mirror)
        let context = sampleContext()
        await recorder.workoutDidStart(context)
        let outcome = await recorder.workoutDidFinish(context)

        XCTAssertEqual(await recorder.savePath(), .watchMirrored)
        XCTAssertTrue(health.saved.isEmpty)
        guard case .saved(let saved) = outcome else {
            return XCTFail("Expected the Watch workout, got \(outcome)")
        }
        XCTAssertEqual(saved.id, mirror.snapshot.workoutID)
        XCTAssertEqual(saved.estimatedKilocalories, 86, accuracy: 0.001)
        XCTAssertFalse(saved.energyIsEstimated)
        XCTAssertEqual(saved.averageHeartRateBPM ?? 0, 120, accuracy: 0.001)
        XCTAssertEqual(saved.maxHeartRateBPM ?? 0, 150, accuracy: 0.001)
    }

    func testInactiveWatchKeepsThePhoneEstimate() async {
        let health = FakeHealthKitService()
        let phone = PhoneEstimateWorkoutRecorder(health: health, isSavingEnabled: { true })
        let mirror = FakeWorkoutMirrorLink()
        mirror.active = false
        let recorder = WatchMirroredWorkoutRecorder(phone: phone, mirror: mirror)
        let context = sampleContext()
        await recorder.workoutDidStart(context)
        let outcome = await recorder.workoutDidFinish(context)
        XCTAssertEqual(await recorder.savePath(), .phoneEstimate)
        XCTAssertEqual(health.saved.count, 1)
        guard case .saved(let saved) = outcome else {
            return XCTFail("Expected a phone estimate")
        }
        XCTAssertTrue(saved.energyIsEstimated)
    }

    func testActiveWatchWithoutAnIdentifierDoesNotFallBackToAnEstimate() async {
        let health = FakeHealthKitService()
        let phone = PhoneEstimateWorkoutRecorder(health: health, isSavingEnabled: { true })
        let mirror = FakeWorkoutMirrorLink()
        mirror.active = true
        mirror.snapshot = WatchHealthSnapshot(workoutID: nil, kilocalories: 10, averageHeartRateBPM: nil, maxHeartRateBPM: nil)
        let recorder = WatchMirroredWorkoutRecorder(phone: phone, mirror: mirror)
        await recorder.workoutDidStart(sampleContext())
        let outcome = await recorder.workoutDidFinish(sampleContext())
        guard case .skipped(.failed) = outcome else {
            return XCTFail("Expected a failed Watch save, got \(outcome)")
        }
        XCTAssertTrue(health.saved.isEmpty)
    }

    @MainActor
    func testRemoteDoneAdvancesThePhoneOnce() async {
        let mirror = FakeWorkoutMirrorLink()
        mirror.active = true
        let bridge = PhoneMirrorBridge(mirror: mirror)
        let (session, _) = makeSession(start: Date(timeIntervalSince1970: 3_000))
        bridge.session = session
        await bridge.install()
        await bridge.publish()
        guard case .currentExercise(let name, let reps, _, _, _) = mirror.sent.last else {
            return XCTFail("Expected the first exercise, got \(String(describing: mirror.sent.last))")
        }
        XCTAssertEqual(name, "Swing")
        XCTAssertEqual(reps, 10)

        await bridge.apply(.done)
        XCTAssertEqual(session.repsByExercise[0], [10])
        guard case .currentExercise(let next, _, _, _, _) = mirror.sent.last else {
            return XCTFail("Expected the next exercise")
        }
        XCTAssertEqual(next, "Squat")

        await bridge.apply(.done)
        guard case .rest = mirror.sent.last else {
            return XCTFail("Expected rest after the round, got \(String(describing: mirror.sent.last))")
        }
        await bridge.apply(.done)
        guard case .currentExercise = mirror.sent.last else {
            return XCTFail("Done during rest should skip to the next round")
        }
        XCTAssertEqual(session.repsByExercise[0], [10])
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
                    prefilledWeight: nil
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

    private func sampleContext() -> WorkoutRecordContext {
        let start = Date(timeIntervalSince1970: 50_000)
        return WorkoutRecordContext(
            circuitName: "Home Circuit",
            roundsCompleted: 1,
            startedAt: start,
            endedAt: start.addingTimeInterval(600),
            activeSeconds: 600,
            existingHealthWorkoutID: nil
        )
    }
}

final class FakeWorkoutMirrorLink: WorkoutMirrorLink, @unchecked Sendable {
    var active = false
    var sent: [WorkoutMirrorMessage] = []
    var snapshot = WatchHealthSnapshot()
    private var handler: (@Sendable (WorkoutMirrorCommand) -> Void)?

    func activate() async -> Bool { active }

    func isActive() async -> Bool { active }

    func send(_ message: WorkoutMirrorMessage) async -> Bool {
        sent.append(message)
        return true
    }

    func setControlHandler(_ handler: @escaping @Sendable (WorkoutMirrorCommand) -> Void) async {
        self.handler = handler
    }

    func healthSnapshot() async -> WatchHealthSnapshot? {
        active ? snapshot : nil
    }
}
