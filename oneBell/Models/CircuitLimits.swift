import Foundation

/// Bounds for the circuit detail steppers. The player clamps to these when a workout starts.
enum CircuitLimits {
    static let rounds = 1...10
    static let restSeconds = 0...300
    static let restStep = 15

    static func clampedRounds(_ value: Int) -> Int {
        min(max(value, rounds.lowerBound), rounds.upperBound)
    }

    static func clampedRest(_ value: Int) -> Int {
        min(max(value, restSeconds.lowerBound), restSeconds.upperBound)
    }
}
