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

    static func roundsAccessibility(_ rounds: Int) -> String {
        rounds == 1 ? "1 round" : "\(rounds) rounds"
    }

    static func restAccessibility(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        let minutes = clamped / 60
        let remainder = clamped % 60
        switch (minutes, remainder) {
        case (0, 0):
            return "0 seconds rest"
        case (0, 1):
            return "1 second rest"
        case (0, let seconds):
            return "\(seconds) seconds rest"
        case (1, 0):
            return "1 minute rest"
        case (let minutes, 0):
            return "\(minutes) minutes rest"
        case (1, 1):
            return "1 minute 1 second rest"
        case (1, let seconds):
            return "1 minute \(seconds) seconds rest"
        case (let minutes, 1):
            return "\(minutes) minutes 1 second rest"
        case (let minutes, let seconds):
            return "\(minutes) minutes \(seconds) seconds rest"
        }
    }
}
