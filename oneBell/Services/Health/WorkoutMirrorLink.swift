import Foundation

struct WatchHealthSnapshot: Equatable, Sendable {
    var workoutID: UUID?
    var kilocalories: Double?
    var averageHeartRateBPM: Double?
    var maxHeartRateBPM: Double?
}

/// Phone side of a mirrored Watch workout. Fakes cover the coordinator tests.
protocol WorkoutMirrorLink: Sendable {
    /// Launches the Watch app when a paired Watch has it installed.
    func activate() async -> Bool
    func isActive() async -> Bool
    /// Returns false when the mirrored session is not connected yet, so the caller can retry.
    func send(_ message: WorkoutMirrorMessage) async -> Bool
    func setControlHandler(_ handler: @escaping @Sendable (WorkoutMirrorCommand) -> Void) async
    func healthSnapshot() async -> WatchHealthSnapshot?
}
