import Foundation

/// Unit stored with a bell weight. Logs keep the unit the trainer picked.
enum MassUnit: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case kilograms
    case pounds

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .kilograms: "kg"
        case .pounds: "lb"
        }
    }
}
