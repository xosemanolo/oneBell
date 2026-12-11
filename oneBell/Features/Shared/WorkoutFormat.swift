import Foundation

/// Short labels shared by the circuit list, detail, and history.
enum WorkoutFormat {
    static func reps(_ count: Int, perSide: Bool) -> String {
        perSide ? "\(count)/side" : "\(count)"
    }

    static func rounds(_ count: Int) -> String {
        count == 1 ? "1 round" : "\(count) rounds"
    }

    static func restBetweenRounds(_ seconds: TimeInterval) -> String {
        let whole = Int(seconds.rounded())
        if whole >= 60, whole % 60 == 0 {
            let minutes = whole / 60
            return minutes == 1 ? "1 min between rounds" : "\(minutes) min between rounds"
        }
        return "\(whole) sec between rounds"
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let whole = max(0, Int(seconds.rounded()))
        let minutes = whole / 60
        let remain = whole % 60
        if minutes == 0 {
            return "\(remain) sec"
        }
        if remain == 0 {
            return minutes == 1 ? "1 min" : "\(minutes) min"
        }
        return "\(minutes) min \(remain) sec"
    }
}
