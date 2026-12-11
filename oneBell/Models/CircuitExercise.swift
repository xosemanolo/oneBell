import Foundation
import SwiftData

/// One ordered step in a circuit: which exercise, and how many reps per round.
@Model
final class CircuitExercise {
    /// Zero-based order. SwiftData does not keep array order, so this field does.
    var position: Int
    var targetReps: Int
    var circuit: Circuit?
    var exercise: Exercise?

    init(position: Int, targetReps: Int) {
        self.position = position
        self.targetReps = targetReps
    }
}
