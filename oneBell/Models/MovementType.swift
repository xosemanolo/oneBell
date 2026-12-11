import Foundation

/// Pattern a kettlebell exercise trains. Used later by the circuit generator.
enum MovementType: String, Codable, CaseIterable, Identifiable, Sendable {
    case armPressRow
    case squatThruster
    case hipHingeSwing
    case fullBody

    var id: String { rawValue }

    var title: String {
        switch self {
        case .armPressRow: "Arm / Press–Row"
        case .squatThruster: "Squat / Thruster"
        case .hipHingeSwing: "Hip Hinge / Swing"
        case .fullBody: "Full Body"
        }
    }
}
