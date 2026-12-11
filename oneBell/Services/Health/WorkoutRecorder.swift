import Foundation

/// Which side writes the single `HKWorkout`. The player only talks to `WorkoutRecorder`.
enum WorkoutSavePath: String, Sendable {
    /// Phone `HKWorkoutBuilder` with an estimated energy. Fallback when no Watch session is active.
    case phoneEstimate
    /// PR B: the Watch `HKLiveWorkoutBuilder` saves. The phone must not write a second workout.
    case watchMirrored
}

struct WorkoutRecordContext: Equatable, Sendable {
    var circuitName: String
    var roundsCompleted: Int
    var startedAt: Date
    var endedAt: Date
    var activeSeconds: TimeInterval
    var existingHealthWorkoutID: UUID?
}

/// One writer for a workout. The phone recorder saves an estimate. PR B adds a recorder
/// that, on start, calls `HKHealthStore.startWatchApp(toHandle:)` with
/// `HealthWorkoutConfigurationFactory.make()` (functional strength training, indoor).
/// The Watch then runs `HKWorkoutSession` + `HKLiveWorkoutBuilder`, mirrors to the phone,
/// and its builder is the only save.
protocol WorkoutRecorder: Sendable {
    func savePath() async -> WorkoutSavePath
    func workoutDidStart(_ context: WorkoutRecordContext) async
    func workoutDidFinish(_ context: WorkoutRecordContext) async -> HealthSaveOutcome
}

/// Phone-only path. `workoutDidStart` does not ask for Health and does not save.
actor PhoneEstimateWorkoutRecorder: WorkoutRecorder {
    private let health: any HealthKitService
    private let isSavingEnabled: @Sendable () -> Bool
    private var savedIDs: [String: UUID] = [:]
    private var inFlight: Set<String> = []

    init(health: any HealthKitService, isSavingEnabled: @escaping @Sendable () -> Bool) {
        self.health = health
        self.isSavingEnabled = isSavingEnabled
    }

    func savePath() async -> WorkoutSavePath {
        .phoneEstimate
    }

    func workoutDidStart(_ context: WorkoutRecordContext) async {}

    func workoutDidFinish(_ context: WorkoutRecordContext) async -> HealthSaveOutcome {
        let key = identity(of: context)
        if context.existingHealthWorkoutID != nil || savedIDs[key] != nil || inFlight.contains(key) {
            return .skipped(.alreadySaved)
        }
        guard isSavingEnabled() else { return .skipped(.disabled) }

        inFlight.insert(key)
        defer { inFlight.remove(key) }

        let availability = await health.availability()
        guard availability == .available else { return .skipped(.unavailable) }

        let state = await health.authorizationState()
        let resolved: HealthAuthorizationState
        switch state {
        case .unavailable:
            return .skipped(.unavailable)
        case .denied:
            return .skipped(.denied)
        case .authorized:
            resolved = .authorized
        case .notDetermined:
            resolved = await health.requestAuthorization()
        }
        guard resolved == .authorized else {
            return .skipped(resolved == .unavailable ? .unavailable : .denied)
        }

        let mass = EnergyEstimate.resolvedBodyMass(kilograms: await health.latestBodyMassKilograms())
        let kilocalories = EnergyEstimate.kilocalories(
            activeSeconds: context.activeSeconds,
            bodyMassKilograms: mass
        )
        let end = context.endedAt > context.startedAt
            ? context.endedAt
            : context.startedAt.addingTimeInterval(1)
        let draft = HealthWorkoutDraft(
            start: context.startedAt,
            end: end,
            activeSeconds: context.activeSeconds,
            bodyMassKilograms: mass,
            estimatedKilocalories: kilocalories,
            metadata: .make(circuitName: context.circuitName, roundsCompleted: context.roundsCompleted)
        )
        let workoutID: UUID
        do {
            workoutID = try await health.saveEstimatedWorkout(draft)
        } catch {
            return .skipped(.failed)
        }
        savedIDs[key] = workoutID
        let heart = await health.heartRate(from: context.startedAt, to: end)
        return .saved(SavedHealthWorkout(
            id: workoutID,
            estimatedKilocalories: kilocalories,
            averageHeartRateBPM: heart?.averageBPM,
            maxHeartRateBPM: heart?.maxBPM
        ))
    }

    private func identity(of context: WorkoutRecordContext) -> String {
        "\(context.circuitName)|\(context.startedAt.timeIntervalSinceReferenceDate)"
    }
}
