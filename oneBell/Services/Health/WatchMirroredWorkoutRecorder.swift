import Foundation

/// Uses the Watch as the Health writer when a mirrored session is active.
/// Otherwise it falls through to the phone estimate.
actor WatchMirroredWorkoutRecorder: WorkoutRecorder {
    private let phone: PhoneEstimateWorkoutRecorder
    private let mirror: any WorkoutMirrorLink
    private var watchActive = false

    init(phone: PhoneEstimateWorkoutRecorder, mirror: any WorkoutMirrorLink) {
        self.phone = phone
        self.mirror = mirror
    }

    func savePath() async -> WorkoutSavePath {
        watchActive ? .watchMirrored : .phoneEstimate
    }

    func workoutDidStart(_ context: WorkoutRecordContext) async {
        watchActive = await mirror.activate()
    }

    func workoutDidFinish(_ context: WorkoutRecordContext) async -> HealthSaveOutcome {
        if watchActive {
            guard let snapshot = await mirror.healthSnapshot(), let id = snapshot.workoutID else {
                return .skipped(.failed)
            }
            return .saved(SavedHealthWorkout(
                id: id,
                estimatedKilocalories: snapshot.kilocalories ?? 0,
                averageHeartRateBPM: snapshot.averageHeartRateBPM,
                maxHeartRateBPM: snapshot.maxHeartRateBPM,
                energyIsEstimated: false
            ))
        }
        return await phone.workoutDidFinish(context)
    }
}
