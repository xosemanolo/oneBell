import Foundation

enum RepsFormat {
    /// Unilateral exercises are prescribed per side (`10/side`).
    static func label(reps: Int, isUnilateral: Bool) -> String {
        isUnilateral ? "\(reps)/side" : "\(reps)"
    }
}

enum DurationFormat {
    static func clock(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        let minutes = clamped / 60
        let remainder = clamped % 60
        if minutes > 0, remainder == 0 {
            return "\(minutes) min"
        }
        if minutes > 0 {
            return "\(minutes) min \(remainder) sec"
        }
        return "\(clamped) sec"
    }
}
