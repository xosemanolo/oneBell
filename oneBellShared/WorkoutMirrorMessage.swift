import Foundation

/// State the phone and Watch exchange over `sendToRemoteWorkoutSession(data:)`.
enum WorkoutMirrorMessage: Codable, Equatable, Sendable {
    case currentExercise(name: String, targetReps: Int, round: Int, totalRounds: Int, isPaused: Bool)
    case round(current: Int, total: Int)
    case rest(remaining: TimeInterval, nextRound: Int, totalRounds: Int, isPaused: Bool)
    case done
    case pause
    case resume
    case end
    case heartRate(bpm: Double)
    case energy(kilocalories: Double)
    case workoutSaved(id: UUID)

    func encoded() throws -> Data {
        try JSONEncoder().encode(self)
    }

    static func decode(_ data: Data) throws -> WorkoutMirrorMessage {
        try JSONDecoder().decode(WorkoutMirrorMessage.self, from: data)
    }
}

/// What the Watch screen shows. Updated only by applying mirror messages.
struct WatchDisplayState: Equatable, Sendable {
    var exerciseName = ""
    var targetReps = 0
    var round = 1
    var totalRounds = 1
    var isResting = false
    var restRemaining: TimeInterval = 0
    var nextRound = 1
    var isPaused = false
    var heartRateBPM: Double?
    var kilocalories: Double?
    var didEnd = false

    func applying(_ message: WorkoutMirrorMessage) -> WatchDisplayState {
        var copy = self
        switch message {
        case .currentExercise(let name, let targetReps, let round, let totalRounds, let isPaused):
            copy.exerciseName = name
            copy.targetReps = targetReps
            copy.round = round
            copy.totalRounds = totalRounds
            copy.isPaused = isPaused
            copy.isResting = false
            copy.didEnd = false
        case .round(let current, let total):
            copy.round = current
            copy.totalRounds = total
        case .rest(let remaining, let nextRound, let totalRounds, let isPaused):
            copy.isResting = true
            copy.restRemaining = remaining
            copy.nextRound = nextRound
            copy.totalRounds = totalRounds
            copy.isPaused = isPaused
            copy.didEnd = false
        case .pause:
            copy.isPaused = true
        case .resume:
            copy.isPaused = false
        case .end:
            copy.didEnd = true
            copy.isResting = false
        case .heartRate(let bpm):
            copy.heartRateBPM = bpm
        case .energy(let kilocalories):
            copy.kilocalories = kilocalories
        case .done, .workoutSaved:
            break
        }
        return copy
    }
}

enum WorkoutMirrorCommand: Equatable, Sendable {
    case done
    case pause
    case resume
    case end
}

enum WorkoutMirrorCoordinator {
    /// The Watch builder is the only Health writer while its session is active.
    static func phoneShouldWriteEstimatedWorkout(watchSessionActive: Bool) -> Bool {
        !watchSessionActive
    }

    static func command(for message: WorkoutMirrorMessage) -> WorkoutMirrorCommand? {
        switch message {
        case .done: return .done
        case .pause: return .pause
        case .resume: return .resume
        case .end: return .end
        default: return nil
        }
    }
}

struct HeartRateAccumulator: Equatable, Sendable {
    private(set) var samples: [Double] = []

    mutating func add(_ bpm: Double) {
        guard bpm > 0 else { return }
        samples.append(bpm)
    }

    var average: Double? {
        guard !samples.isEmpty else { return nil }
        return samples.reduce(0, +) / Double(samples.count)
    }

    var max: Double? {
        samples.max()
    }
}
