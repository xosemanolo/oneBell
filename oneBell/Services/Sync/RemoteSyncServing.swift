import Foundation

/// A future backend. The phone is the source of truth until this has a real implementation.
protocol RemoteSyncServing: Sendable {
    func push(logs: [WorkoutLogSnapshot]) async throws
    func pullLogs(since: Date?) async throws -> [WorkoutLogSnapshot]
}

struct UnavailableRemoteSync: RemoteSyncServing {
    func push(logs: [WorkoutLogSnapshot]) async throws {
        throw ServiceUnavailable.notImplemented(feature: "Remote sync")
    }

    func pullLogs(since: Date?) async throws -> [WorkoutLogSnapshot] {
        throw ServiceUnavailable.notImplemented(feature: "Remote sync")
    }
}
