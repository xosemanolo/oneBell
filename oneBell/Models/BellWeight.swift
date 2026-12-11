import Foundation

enum WeightUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case kilograms = "kg"
    case pounds = "lb"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .kilograms: "Kilograms"
        case .pounds: "Pounds"
        }
    }
}

/// The bell used for a logged workout. Stored as a value plus a unit, not converted.
struct BellWeight: Codable, Hashable, Sendable {
    var value: Double
    var unit: WeightUnit

    var formatted: String {
        let number: String
        if value.rounded() == value {
            number = String(Int(value))
        } else {
            number = String(value)
        }
        return "\(number) \(unit.rawValue)"
    }
}
