import Foundation

/// Authorization the UI can show before HealthKit is linked.
enum HealthAuthorizationState: Equatable, Sendable {
    case unavailable
    case notDetermined
    case authorized
    case denied
}

/// One day of cardio the planner can read later (energy, heart rate).
struct CardioDaySummary: Equatable, Sendable, Identifiable {
    var day: Date
    var activeEnergyKilocalories: Double?
    var averageHeartRate: Double?

    var id: Date { day }
}

enum HealthStoreError: Error, Equatable, Sendable {
    case unavailable
}

/// Read and write boundary for Apple Health.
///
/// The HealthKit adapter will adopt this. It takes `WorkoutLogSnapshot` values,
/// never SwiftData models. When you add the adapter, turn on the HealthKit
/// capability and set `NSHealthShareUsageDescription` and
/// `NSHealthUpdateUsageDescription`.
protocol HealthStoring: Sendable {
    func authorizationState() async -> HealthAuthorizationState
    func requestAuthorization() async throws
    func saveWorkout(_ snapshot: WorkoutLogSnapshot) async throws
    func recentCardio(days: Int) async throws -> [CardioDaySummary]
}

/// Bound until HealthKit is added. Calls fail in a way the UI can explain.
struct UnavailableHealthStore: HealthStoring, Sendable {
    func authorizationState() async -> HealthAuthorizationState {
        .unavailable
    }

    func requestAuthorization() async throws {
        throw HealthStoreError.unavailable
    }

    func saveWorkout(_: WorkoutLogSnapshot) async throws {
        throw HealthStoreError.unavailable
    }

    func recentCardio(days _: Int) async throws -> [CardioDaySummary] {
        throw HealthStoreError.unavailable
    }
}
