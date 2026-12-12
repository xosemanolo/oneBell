import Foundation
import HealthKit

/// Watch-side session. The live type owns `HKWorkoutSession` and `HKLiveWorkoutBuilder`.
protocol WatchSessionControlling: AnyObject {
    func start(
        _ configuration: HKWorkoutConfiguration,
        onMessage: @escaping @Sendable (WorkoutMirrorMessage) -> Void
    ) async
    func send(_ message: WorkoutMirrorMessage) async
    func finishWorkout() async -> UUID?
}
