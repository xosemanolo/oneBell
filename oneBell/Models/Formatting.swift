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

    /// Elapsed workout time. Fractional seconds are dropped.
    static func stopwatch(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval.rounded(.down)))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }

    /// Rest countdown. A fractional second still shows the second in progress, and 0 shows `0:00`.
    static func countdown(_ remaining: TimeInterval) -> String {
        let seconds = max(0, Int(ceil(remaining - 1e-9)))
        let minutes = seconds / 60
        let remainder = seconds % 60
        return String(format: "%d:%02d", minutes, remainder)
    }
}
