import Foundation

enum HealthAuthorizationState: String, Codable, Sendable {
    case unavailable
    case notDetermined
    case authorized
    case denied
}

struct CardioSnapshot: Codable, Hashable, Sendable {
    var averageHeartRateBPM: Double?
    var activeEnergyKilocalories: Double?
}

/// Apple Health: write a finished workout, read heart rate and active energy.
/// HealthKit is not linked in this skeleton. Add a concrete type beside `UnavailableHealthStore`.
protocol HealthStoreServing: Sendable {
    func authorizationState() async -> HealthAuthorizationState
    func requestAuthorization() async throws
    func saveWorkout(_ log: WorkoutLogSnapshot) async throws
    func cardioMetrics(for log: WorkoutLogSnapshot) async throws -> CardioSnapshot
}

struct UnavailableHealthStore: HealthStoreServing {
    func authorizationState() async -> HealthAuthorizationState {
        .unavailable
    }

    func requestAuthorization() async throws {
        throw ServiceUnavailable.notImplemented(feature: "HealthKit")
    }

    func saveWorkout(_ log: WorkoutLogSnapshot) async throws {
        throw ServiceUnavailable.notImplemented(feature: "HealthKit")
    }

    func cardioMetrics(for log: WorkoutLogSnapshot) async throws -> CardioSnapshot {
        throw ServiceUnavailable.notImplemented(feature: "HealthKit")
    }
}
