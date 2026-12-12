import Foundation

/// Apple Health access for one workout writer. The phone asks only when a workout
/// is saved, or when the Settings toggle is turned on. It does not ask at launch.
protocol HealthKitService: Sendable {
    func availability() async -> HealthAvailability
    func authorizationState() async -> HealthAuthorizationState
    /// Prompts only if Health is available. Callers decide when that is allowed.
    func requestAuthorization() async -> HealthAuthorizationState
    /// Latest body mass in kilograms, or nil when Health has none or reading is off.
    func latestBodyMassKilograms() async -> Double?
    func saveEstimatedWorkout(_ draft: HealthWorkoutDraft) async throws -> UUID
    /// Average and max heart rate for samples that start inside the window.
    func heartRate(from start: Date, to end: Date) async -> HeartRateSummary?
}

enum HealthAvailability: Equatable, Sendable {
    case available
    case unavailable
}

enum HealthAuthorizationState: String, Codable, Sendable {
    case unavailable
    case notDetermined
    case authorized
    case denied
}

struct HeartRateSummary: Equatable, Sendable {
    var averageBPM: Double
    var maxBPM: Double
}

/// MET 6.0 strength work. Hours are active time only; paused time is not included.
enum EnergyEstimate {
    static let met: Double = 6
    static let defaultBodyMassKilograms: Double = 80

    static func kilocalories(
        activeSeconds: TimeInterval,
        bodyMassKilograms: Double,
        met: Double = EnergyEstimate.met
    ) -> Double {
        let hours = max(0, activeSeconds) / 3600
        let mass = bodyMassKilograms > 0 ? bodyMassKilograms : defaultBodyMassKilograms
        return met * mass * hours
    }

    static func resolvedBodyMass(kilograms: Double?) -> Double {
        guard let kilograms, kilograms > 0 else { return defaultBodyMassKilograms }
        return kilograms
    }
}

struct HealthWorkoutMetadata: Equatable, Sendable {
    var brandName: String
    var circuitName: String
    var roundsCompleted: Int
    var energyIsEstimated: Bool

    static func make(circuitName: String, roundsCompleted: Int) -> HealthWorkoutMetadata {
        HealthWorkoutMetadata(
            brandName: "oneBell",
            circuitName: circuitName,
            roundsCompleted: roundsCompleted,
            energyIsEstimated: true
        )
    }
}

enum HealthMetadata {
    /// Same value as `HKMetadataKeyWorkoutBrandName`.
    static let brandKey = "HKWorkoutBrandName"
    static let circuitNameKey = "com.example.onebell.circuitName"
    static let roundsKey = "com.example.onebell.rounds"
    static let energyEstimatedKey = "com.example.onebell.energyEstimated"
}

struct HealthWorkoutDraft: Equatable, Sendable {
    var start: Date
    var end: Date
    var activeSeconds: TimeInterval
    var bodyMassKilograms: Double
    var estimatedKilocalories: Double
    var metadata: HealthWorkoutMetadata
}

struct SavedHealthWorkout: Equatable, Sendable {
    var id: UUID
    var estimatedKilocalories: Double
    var averageHeartRateBPM: Double?
    var maxHeartRateBPM: Double?
    /// False when the Watch builder saved the real active energy.
    var energyIsEstimated: Bool = true
}

enum HealthSkipReason: Equatable, Sendable {
    case unavailable
    case denied
    case disabled
    case alreadySaved
    case failed
}

enum HealthSaveOutcome: Equatable, Sendable {
    case saved(SavedHealthWorkout)
    case skipped(HealthSkipReason)
}

enum HealthSummaryCopy {
    static let savedTitle = "Saved to Apple Health"

    static func energy(_ kilocalories: Double, estimated: Bool = true) -> String {
        let rounded = Int(kilocalories.rounded())
        if estimated {
            return "~\(rounded) kcal est."
        }
        return "\(rounded) kcal"
    }

    static func heartRate(average: Double, max: Double) -> String {
        "\(Int(average.rounded())) avg · \(Int(max.rounded())) max"
    }

    static func note(for reason: HealthSkipReason) -> String {
        switch reason {
        case .unavailable:
            return "Apple Health isn't available on this device. The workout is in History."
        case .denied:
            return "Apple Health access is off, so this workout stayed in History."
        case .disabled:
            return "Saving to Apple Health is turned off. The workout is in History."
        case .alreadySaved:
            return "This workout is already in Apple Health."
        case .failed:
            return "Couldn't save to Apple Health. The workout is still in History."
        }
    }
}

/// Missing key means on, so the first saved workout can ask for Health.
struct HealthSavingPreference: Sendable {
    static let storageKey = "saveWorkoutsToAppleHealth"
    /// `nil` uses `UserDefaults.standard`. A name opens that suite when the value is read or written.
    var suiteName: String?

    static var standard: HealthSavingPreference {
        HealthSavingPreference(suiteName: nil)
    }

    private var defaults: UserDefaults {
        guard let suiteName else { return .standard }
        return UserDefaults(suiteName: suiteName) ?? .standard
    }

    var isEnabled: Bool {
        get {
            guard defaults.object(forKey: Self.storageKey) != nil else { return true }
            return defaults.bool(forKey: Self.storageKey)
        }
        nonmutating set {
            defaults.set(newValue, forKey: Self.storageKey)
        }
    }
}
