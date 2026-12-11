import Foundation

/// Time source for a workout. Tests move `ManualClock.now` instead of sleeping.
protocol SessionClock: AnyObject {
    var now: Date { get }
}

final class SystemSessionClock: SessionClock {
    var now: Date { Date() }
}

final class ManualClock: SessionClock {
    var now: Date

    init(_ now: Date) {
        self.now = now
    }
}
