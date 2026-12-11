import Foundation

/// Movement pattern used to group exercises and, later, to drive a circuit generator.
enum MovementType: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    /// Presses, rows, and other upper-body patterns.
    case pressRow
    /// Squats, lunges, and thrusters.
    case squatThruster
    /// Swings, deadlifts, and other hip-hinge patterns.
    case hipHinge
    /// Moves that cross patterns, such as get-ups, snatches, and complexes.
    case fullBody

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pressRow: "Arm / Press-Row"
        case .squatThruster: "Squat / Thruster"
        case .hipHinge: "Hip Hinge / Swing"
        case .fullBody: "Full Body"
        }
    }
}
