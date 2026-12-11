import Foundation

/// A kettlebell weight. Persistence stores the value and unit separately so logs
/// can be filtered later; this type is the value those fields round-trip through.
struct BellWeight: Hashable, Codable, Sendable {
    var value: Double
    var unit: MassUnit

    /// International avoirdupois pound. HealthKit and any future sync speak kilograms.
    static let kilogramsPerPound = 0.45359237

    var kilograms: Double {
        switch unit {
        case .kilograms:
            value
        case .pounds:
            value * Self.kilogramsPerPound
        }
    }

    var pounds: Double {
        switch unit {
        case .pounds:
            value
        case .kilograms:
            value / Self.kilogramsPerPound
        }
    }

    func converted(to target: MassUnit) -> BellWeight {
        switch target {
        case .kilograms:
            BellWeight(value: kilograms, unit: .kilograms)
        case .pounds:
            BellWeight(value: pounds, unit: .pounds)
        }
    }

    /// Whole numbers stay whole (`24 kg`). Tenths show one decimal (`17.5 lb`).
    var displayText: String {
        let tenths = (value * 10).rounded() / 10
        let number: String
        if tenths == tenths.rounded() {
            number = String(Int(tenths))
        } else {
            number = String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), tenths)
        }
        return "\(number) \(unit.symbol)"
    }
}
