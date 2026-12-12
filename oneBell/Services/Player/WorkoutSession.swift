import Foundation
import Observation

enum WorkoutSessionState: Equatable {
    case exercise(round: Int, index: Int)
    case rest(endsAt: Date, nextRound: Int)
    case paused(PausedWorkout)
    case finished
}

struct PausedWorkout: Equatable {
    var resume: WorkoutResume
    var elapsed: TimeInterval
}

enum WorkoutResume: Equatable {
    case exercise(round: Int, index: Int)
    case rest(remaining: TimeInterval, nextRound: Int)
}

enum WorkoutSessionSignal: Equatable {
    /// Rest hit zero on its own. The view plays the haptic and sound.
    case restEnded
    case finished
}

/// Rep-based workout. Elapsed time and rest both come from `SessionClock` dates,
/// so backgrounding does not drop or double-count seconds.
@MainActor
@Observable
final class WorkoutSession {
    let plan: WorkoutPlan
    private let clock: SessionClock

    private(set) var state: WorkoutSessionState
    /// Reps the user is about to log for the exercise on screen.
    var draftReps: Int
    /// Completed reps for each step, one entry per round they tapped Done.
    private(set) var repsByExercise: [[Int]]
    /// One bell per exercise for the whole session. Nil until the user sets one, unless prefilled.
    var weights: [BellWeight?]

    private let startedAt: Date
    /// Wall-clock end, including pauses. Set when the session finishes.
    private(set) var endedAt: Date?
    private var runStartedAt: Date
    private var elapsedOffset: TimeInterval
    private var frozenElapsed: TimeInterval? = nil
    /// Bumped on every refresh so the screen re-reads the clock.
    private(set) var tick: Date

    init(plan: WorkoutPlan, clock: SessionClock) {
        self.plan = plan
        self.clock = clock
        let now = clock.now
        self.startedAt = now
        self.runStartedAt = now
        self.elapsedOffset = 0
        self.tick = now
        self.repsByExercise = Array(repeating: [], count: plan.steps.count)
        self.weights = plan.steps.map(\.prefilledWeight)
        if plan.rounds > 0, let first = plan.steps.first {
            self.state = .exercise(round: 0, index: 0)
            self.draftReps = first.targetReps
        } else {
            self.state = .finished
            self.draftReps = 0
            self.frozenElapsed = 0
        }
    }

    var isPaused: Bool {
        if case .paused = state { return true }
        return false
    }

    var isFinished: Bool {
        if case .finished = state { return true }
        return false
    }

    var showsRest: Bool {
        switch state {
        case .rest:
            return true
        case .paused(let paused):
            if case .rest = paused.resume { return true }
            return false
        default:
            return false
        }
    }

    var hasCompletedSet: Bool {
        repsByExercise.contains { !$0.isEmpty }
    }

    var currentRoundIndex: Int? {
        switch state {
        case .exercise(let round, _):
            return round
        case .paused(let paused):
            if case .exercise(let round, _) = paused.resume {
                return round
            }
            return nil
        default:
            return nil
        }
    }

    var currentStepIndex: Int? {
        switch state {
        case .exercise(_, let index):
            return index
        case .paused(let paused):
            if case .exercise(_, let index) = paused.resume {
                return index
            }
            return nil
        default:
            return nil
        }
    }

    var currentStep: WorkoutPlan.Step? {
        guard let index = currentStepIndex, plan.steps.indices.contains(index) else { return nil }
        return plan.steps[index]
    }

    var nextUpText: String? {
        guard let round = currentRoundIndex, let index = currentStepIndex else { return nil }
        if index + 1 < plan.steps.count {
            return "Next · \(plan.steps[index + 1].name)"
        }
        if round + 1 < plan.rounds, let first = plan.steps.first {
            return "Rest, then \(first.name)"
        }
        return "Last exercise"
    }

    var restPreviewName: String? {
        plan.steps.first?.name
    }

    /// 0-based round that starts when rest ends. Nil when the session is not resting.
    var upcomingRoundIndex: Int? {
        switch state {
        case .rest(_, let nextRound):
            return nextRound
        case .paused(let paused):
            if case .rest(_, let nextRound) = paused.resume {
                return nextRound
            }
            return nil
        default:
            return nil
        }
    }

    func mirrorMessage() -> WorkoutMirrorMessage {
        WorkoutMirrorSnapshot.message(
            isFinished: isFinished,
            isPaused: isPaused,
            showsRest: showsRest,
            restRemaining: restRemaining(),
            roundIndex: currentRoundIndex,
            restNextRound: upcomingRoundIndex,
            totalRounds: plan.rounds,
            exerciseName: currentStep?.name ?? "",
            targetReps: currentStep?.targetReps ?? 0
        )
    }

    func elapsed() -> TimeInterval {
        if let frozenElapsed {
            return frozenElapsed
        }
        switch state {
        case .paused(let paused):
            return paused.elapsed
        default:
            return max(0, elapsedOffset + clock.now.timeIntervalSince(runStartedAt))
        }
    }

    func restRemaining() -> TimeInterval? {
        switch state {
        case .rest(let endsAt, _):
            return max(0, endsAt.timeIntervalSince(clock.now))
        case .paused(let paused):
            if case .rest(let remaining, _) = paused.resume {
                return remaining
            }
            return nil
        default:
            return nil
        }
    }

    func adjustDraftReps(by delta: Int) {
        guard currentStep != nil, !isPaused, !isFinished else { return }
        draftReps = max(0, draftReps + delta)
    }

    func adjustCurrentWeight(by step: Double) {
        guard let index = currentStepIndex, !isPaused, !isFinished else { return }
        guard var weight = weights[index] else {
            if step > 0 {
                weights[index] = BellWeight(value: 16, unit: .kilograms)
            }
            return
        }
        let next = weight.value + step
        if next <= 0 {
            weights[index] = nil
        } else {
            weight.value = next
            weights[index] = weight
        }
    }

    func toggleCurrentWeightUnit() {
        guard let index = currentStepIndex, var weight = weights[index], !isPaused, !isFinished else { return }
        weight.unit = weight.unit == .kilograms ? .pounds : .kilograms
        weights[index] = weight
    }

    @discardableResult
    func done() -> WorkoutSessionSignal? {
        guard case .exercise(let round, let index) = state else { return nil }
        guard plan.steps.indices.contains(index) else { return nil }
        repsByExercise[index].append(max(0, draftReps))

        let nextIndex = index + 1
        if nextIndex < plan.steps.count {
            showExercise(round: round, index: nextIndex)
            return nil
        }
        let nextRound = round + 1
        if nextRound >= plan.rounds {
            finish()
            return .finished
        }
        if plan.restSeconds <= 0 {
            showExercise(round: nextRound, index: 0)
            return nil
        }
        let endsAt = clock.now.addingTimeInterval(TimeInterval(plan.restSeconds))
        state = .rest(endsAt: endsAt, nextRound: nextRound)
        return nil
    }

    func skipRest() {
        guard case .rest(_, let nextRound) = state else { return }
        showExercise(round: nextRound, index: 0)
    }

    func addRest(seconds: TimeInterval = 15) {
        guard seconds > 0, case .rest(let endsAt, let nextRound) = state else { return }
        state = .rest(endsAt: endsAt.addingTimeInterval(seconds), nextRound: nextRound)
    }

    func pause() {
        switch state {
        case .exercise(let round, let index):
            state = .paused(PausedWorkout(
                resume: .exercise(round: round, index: index),
                elapsed: elapsed()
            ))
        case .rest(let endsAt, let nextRound):
            let remaining = max(0, endsAt.timeIntervalSince(clock.now))
            state = .paused(PausedWorkout(
                resume: .rest(remaining: remaining, nextRound: nextRound),
                elapsed: elapsed()
            ))
        case .paused, .finished:
            break
        }
    }

    func resume() {
        guard case .paused(let paused) = state else { return }
        elapsedOffset = paused.elapsed
        runStartedAt = clock.now
        switch paused.resume {
        case .exercise(let round, let index):
            state = .exercise(round: round, index: index)
        case .rest(let remaining, let nextRound):
            state = .rest(
                endsAt: clock.now.addingTimeInterval(remaining),
                nextRound: nextRound
            )
        }
    }

    /// Call on a short interval and whenever the app becomes active.
    @discardableResult
    func refresh() -> WorkoutSessionSignal? {
        tick = clock.now
        guard case .rest(let endsAt, let nextRound) = state else { return nil }
        if clock.now >= endsAt {
            showExercise(round: nextRound, index: 0)
            return .restEnded
        }
        return nil
    }

    /// Leaves the workout finished with only the sets that were marked done.
    func endEarly() {
        guard !isFinished else { return }
        finish()
    }

    func makeLogDraft() -> WorkoutLogDraft {
        var results: [ExerciseResultDraft] = []
        for (index, step) in plan.steps.enumerated() {
            let reps = repsByExercise[index]
            guard !reps.isEmpty else { continue }
            results.append(ExerciseResultDraft(
                exerciseID: step.exerciseID,
                exerciseName: step.name,
                sortOrder: index,
                targetReps: step.targetReps,
                repsByRound: reps,
                isUnilateral: step.isUnilateral,
                bellWeight: weights[index]
            ))
        }
        let completedCounts = repsByExercise.map(\.count)
        let fullRounds = completedCounts.min() ?? 0
        return WorkoutLogDraft(
            circuitID: plan.circuitID,
            circuitName: plan.circuitName,
            performedAt: startedAt,
            roundsCompleted: fullRounds,
            durationSeconds: max(0, Int(elapsed().rounded())),
            bellWeight: sharedWeight(in: results),
            results: results
        )
    }

    var totalReps: Int {
        repsByExercise.reduce(0) { $0 + $1.reduce(0, +) }
    }

    private func sharedWeight(in results: [ExerciseResultDraft]) -> BellWeight? {
        guard let first = results.first?.bellWeight else { return nil }
        guard results.allSatisfy({ $0.bellWeight == first }) else { return nil }
        return first
    }

    private func showExercise(round: Int, index: Int) {
        state = .exercise(round: round, index: index)
        if plan.steps.indices.contains(index) {
            draftReps = plan.steps[index].targetReps
        }
    }

    /// Dates and active time for the single Health writer. Active time excludes pauses.
    func healthContext(existingHealthWorkoutID: UUID?) -> WorkoutRecordContext {
        let active = max(0, elapsed())
        let end = endedAt ?? clock.now
        let safeEnd = end > startedAt ? end : startedAt.addingTimeInterval(max(active, 1))
        return WorkoutRecordContext(
            circuitName: plan.circuitName,
            roundsCompleted: makeLogDraft().roundsCompleted,
            startedAt: startedAt,
            endedAt: safeEnd,
            activeSeconds: active,
            existingHealthWorkoutID: existingHealthWorkoutID
        )
    }

    private func finish() {
        frozenElapsed = elapsed()
        endedAt = clock.now
        state = .finished
    }
}
