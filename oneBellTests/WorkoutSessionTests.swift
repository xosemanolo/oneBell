import XCTest
@testable import oneBell

final class WorkoutSessionTests: XCTestCase {
    @MainActor
    func testRoundsAdvanceAndRestSitsOnlyBetweenRounds() {
        let (session, clock) = makeSession()
        XCTAssertEqual(session.draftReps, 10)

        session.done()
        XCTAssertEqual(session.repsByExercise[0], [10])
        guard case .exercise(round: 0, index: 1) = session.state else {
            return XCTFail("Expected the second exercise, got \(session.state)")
        }
        XCTAssertEqual(session.draftReps, 8)
        XCTAssertFalse(session.showsRest)

        session.done()
        guard case .rest(let endsAt, let nextRound) = session.state else {
            return XCTFail("Expected rest after the round, got \(session.state)")
        }
        XCTAssertEqual(nextRound, 1)
        XCTAssertEqual(endsAt, clock.now.addingTimeInterval(60))

        session.skipRest()
        guard case .exercise(round: 1, index: 0) = session.state else {
            return XCTFail("Expected round 2, got \(session.state)")
        }

        session.done()
        session.done()
        XCTAssertTrue(session.isFinished)
        XCTAssertFalse(session.showsRest)
        XCTAssertEqual(session.repsByExercise[0], [10, 10])
        XCTAssertEqual(session.repsByExercise[1], [8, 8])

        let draft = session.makeLogDraft()
        XCTAssertEqual(draft.roundsCompleted, 2)
        XCTAssertEqual(draft.results.map(\.repsByRound), [[10, 10], [8, 8]])
        XCTAssertEqual(draft.results[0].bellWeight, BellWeight(value: 16, unit: .kilograms))
        XCTAssertNil(draft.results[1].bellWeight)
        XCTAssertNil(draft.bellWeight)
    }

    @MainActor
    func testZeroRestSkipsTheRestScreen() {
        let (session, _) = makeSession(rest: 0)
        session.done()
        session.done()
        guard case .exercise(round: 1, index: 0) = session.state else {
            return XCTFail("Expected the next round with no rest, got \(session.state)")
        }
    }

    @MainActor
    func testSkipRestAndExtraFifteenSeconds() {
        let (session, _) = makeSession()
        session.done()
        session.done()
        let remaining = session.restRemaining() ?? -1
        session.addRest()
        XCTAssertEqual(session.restRemaining() ?? -1, remaining + 15, accuracy: 0.001)
        session.skipRest()
        XCTAssertFalse(session.showsRest)
        guard case .exercise(round: 1, index: 0) = session.state else {
            return XCTFail("Skip rest should open the next round")
        }
    }

    @MainActor
    func testPauseFreezesElapsedTimeAndRest() {
        let start = Date(timeIntervalSince1970: 1_000)
        let (session, clock) = makeSession(start: start)

        clock.now = start.addingTimeInterval(10)
        session.pause()
        XCTAssertEqual(session.elapsed(), 10, accuracy: 0.001)
        clock.now = start.addingTimeInterval(40)
        XCTAssertEqual(session.elapsed(), 10, accuracy: 0.001)
        session.done()
        XCTAssertTrue(session.repsByExercise.allSatisfy(\.isEmpty))

        session.resume()
        clock.now = start.addingTimeInterval(45)
        XCTAssertEqual(session.elapsed(), 15, accuracy: 0.001)

        session.done()
        session.done()
        clock.now = start.addingTimeInterval(50)
        XCTAssertEqual(session.restRemaining() ?? -1, 55, accuracy: 0.001)
        session.pause()
        let frozenRest = session.restRemaining()
        clock.now = start.addingTimeInterval(80)
        XCTAssertEqual(session.restRemaining() ?? -1, frozenRest ?? -1, accuracy: 0.001)
        XCTAssertEqual(session.elapsed(), 20, accuracy: 0.001)
        session.addRest()
        session.skipRest()
        XCTAssertEqual(session.restRemaining() ?? -1, frozenRest ?? -1, accuracy: 0.001)

        session.resume()
        clock.now = start.addingTimeInterval(90)
        XCTAssertEqual(session.restRemaining() ?? -1, 45, accuracy: 0.001)
        XCTAssertEqual(session.elapsed(), 30, accuracy: 0.001)
    }

    @MainActor
    func testRestCompletesFromTheEndDateAfterTimeJumps() {
        let start = Date(timeIntervalSince1970: 1_000)
        let (session, clock) = makeSession(start: start)
        session.done()
        session.done()
        clock.now = start.addingTimeInterval(120)
        XCTAssertEqual(session.refresh(), .restEnded)
        guard case .exercise(round: 1, index: 0) = session.state else {
            return XCTFail("Rest should advance when the end date has passed, got \(session.state)")
        }
        XCTAssertNil(session.refresh())
    }

    @MainActor
    func testRepDefaultsEditsAndWeightPrefill() {
        let (session, _) = makeSession()
        XCTAssertEqual(session.weights[0], BellWeight(value: 16, unit: .kilograms))
        XCTAssertNil(session.weights[1])

        session.adjustDraftReps(by: -3)
        XCTAssertEqual(session.draftReps, 7)
        session.adjustCurrentWeight(by: 1)
        XCTAssertEqual(session.weights[0], BellWeight(value: 17, unit: .kilograms))
        session.done()
        XCTAssertEqual(session.repsByExercise[0], [7])

        XCTAssertEqual(session.draftReps, 8)
        session.adjustCurrentWeight(by: 1)
        XCTAssertEqual(session.weights[1], BellWeight(value: 16, unit: .kilograms))
        session.done()

        let draft = session.makeLogDraft()
        XCTAssertEqual(draft.roundsCompleted, 1)
        XCTAssertEqual(draft.results.map(\.repsByRound), [[7], [8]])
        XCTAssertEqual(draft.results.map(\.bellWeight), [
            BellWeight(value: 17, unit: .kilograms),
            BellWeight(value: 16, unit: .kilograms),
        ])
        XCTAssertNil(draft.bellWeight)
        XCTAssertEqual(session.totalReps, 15)
    }

    @MainActor
    func testSessionUsesThePlansRoundsAndRest() {
        let start = Date(timeIntervalSince1970: 1_000)
        let clock = ManualClock(start)
        let plan = WorkoutPlan(
            circuitID: nil,
            circuitName: "Short",
            rounds: 3,
            restSeconds: 45,
            steps: [
                WorkoutPlan.Step(
                    id: UUID(),
                    exerciseID: nil,
                    name: "Swing",
                    targetReps: 5,
                    isUnilateral: false,
                    prefilledWeight: nil
                ),
            ]
        )
        let session = WorkoutSession(plan: plan, clock: clock)

        session.done()
        XCTAssertEqual(session.restRemaining() ?? -1, 45, accuracy: 0.001)
        session.skipRest()
        session.done()
        session.skipRest()
        session.done()

        XCTAssertTrue(session.isFinished)
        XCTAssertEqual(session.repsByExercise[0], [5, 5, 5])
        XCTAssertEqual(session.makeLogDraft().roundsCompleted, 3)
    }

    @MainActor
    func testEarlyEndKeepsOnlyCompletedSets() {
        let start = Date(timeIntervalSince1970: 1_000)
        let (session, clock) = makeSession(start: start)
        clock.now = start.addingTimeInterval(25)
        session.adjustDraftReps(by: -2)
        session.done()
        session.endEarly()

        XCTAssertTrue(session.isFinished)
        let draft = session.makeLogDraft()
        XCTAssertEqual(draft.roundsCompleted, 0)
        XCTAssertEqual(draft.durationSeconds, 25)
        XCTAssertEqual(draft.results.map(\.exerciseName), ["Swing"])
        XCTAssertEqual(draft.results.map(\.repsByRound), [[8]])

        clock.now = start.addingTimeInterval(400)
        XCTAssertEqual(session.elapsed(), 25, accuracy: 0.001)
        session.done()
        XCTAssertEqual(session.repsByExercise[0], [8])
    }

    @MainActor
    private func makeSession(
        rounds: Int = 2,
        rest: Int = 60,
        start: Date = Date(timeIntervalSince1970: 1_000)
    ) -> (WorkoutSession, ManualClock) {
        let clock = ManualClock(start)
        let plan = WorkoutPlan(
            circuitID: UUID(),
            circuitName: "Test",
            rounds: rounds,
            restSeconds: rest,
            steps: [
                WorkoutPlan.Step(
                    id: UUID(),
                    exerciseID: UUID(),
                    name: "Swing",
                    targetReps: 10,
                    isUnilateral: true,
                    prefilledWeight: BellWeight(value: 16, unit: .kilograms),
                    referenceVideoURL: nil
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
}
