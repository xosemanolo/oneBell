import Foundation

enum LibraryName {
    static let corkscrew = "Corkscrew"
    static let thruster = "Thruster"
    static let rowRotateHighPull = "Row, Rotate, High Pull, Rotate"
    static let cleanToPrisonerSquat = "Clean to Prisoner Squat"
    static let singleArmSwingSquat = "Single-Arm Swing Squat"
}

struct ExerciseSeed: Codable, Hashable, Identifiable, Sendable {
    var id: UUID
    var name: String
    var movementType: MovementType
    var isUnilateral: Bool
    var notes: String?
    var referenceVideoURL: String?
}

/// Built-in kettlebell movements. `isCustom` is always false; people add their own later.
enum ExerciseLibrary {
    static let all: [ExerciseSeed] = hipHinge + squat + arm + fullBody

    static func named(_ name: String) -> ExerciseSeed? {
        all.first { $0.name == name }
    }

    static let hipHinge: [ExerciseSeed] = [
        exercise(1, "Two-Hand Swing", .hipHingeSwing,
                 notes: "Hinge and hike the bell, then stand tall. Both hands."),
        exercise(2, "One-Arm Swing", .hipHingeSwing, unilateral: true,
                 notes: "Same hinge as the two-hand swing, one hand. Switch sides."),
        exercise(3, "Deadlift", .hipHingeSwing,
                 notes: "Hinge down to the bell, then stand up."),
        exercise(4, "Single-Arm Deadlift", .hipHingeSwing, unilateral: true,
                 notes: "Deadlift with the bell in one hand."),
        exercise(5, "Single-Leg Deadlift", .hipHingeSwing, unilateral: true,
                 notes: "Hinge on one leg. Bell in the opposite hand."),
        exercise(6, "Romanian Deadlift", .hipHingeSwing,
                 notes: "Soft-knee hinge. The bell stays close to the legs."),
        exercise(7, "One-Arm High Pull", .hipHingeSwing, unilateral: true,
                 notes: "Swing path, then pull the elbow to chest height."),
    ]

    static let squat: [ExerciseSeed] = [
        exercise(8, "Goblet Squat", .squatThruster,
                 notes: "Both hands on one bell at the chest."),
        exercise(9, "Double Front Squat", .squatThruster,
                 notes: "A bell racked on each side."),
        exercise(10, LibraryName.thruster, .squatThruster,
                 notes: "Squat and drive the bell overhead. Count total reps, not per side."),
        exercise(11, "Single-Arm Thruster", .squatThruster, unilateral: true,
                 notes: "Thruster with one bell. Per side."),
        exercise(12, "Reverse Lunge", .squatThruster, unilateral: true,
                 notes: "Step back into a lunge. Bell at the chest or in the rack."),
        exercise(13, "Overhead Squat", .squatThruster, unilateral: true,
                 notes: "Squat with the bell locked out overhead. Per side."),
    ]

    static let arm: [ExerciseSeed] = [
        exercise(14, "Strict Press", .armPressRow, unilateral: true,
                 notes: "Press one bell from the rack to lockout, no leg drive."),
        exercise(15, "Push Press", .armPressRow, unilateral: true,
                 notes: "Dip and drive, then press."),
        exercise(16, "See-Saw Press", .armPressRow, unilateral: true,
                 notes: "Two bells. One rises as the other lowers."),
        exercise(17, "Bottoms-Up Press", .armPressRow, unilateral: true,
                 notes: "Press with the bell inverted."),
        exercise(18, "Single-Arm Row", .armPressRow, unilateral: true,
                 notes: "Hinge and row the bell to the hip."),
        exercise(19, "Renegade Row", .armPressRow, unilateral: true,
                 notes: "Plank on the bells and row one at a time."),
        exercise(20, "Floor Press", .armPressRow, unilateral: true,
                 notes: "Press from the floor."),
        exercise(21, "Halo", .armPressRow, unilateral: true,
                 notes: "Circle the bell around the head. Count one rep per direction."),
    ]

    static let fullBody: [ExerciseSeed] = [
        exercise(22, "Turkish Get-Up", .fullBody, unilateral: true,
                 notes: "Floor to standing with the bell locked out, then back down."),
        exercise(23, "Half Get-Up", .fullBody, unilateral: true,
                 notes: "Get-up through the tall sit or half kneeling."),
        exercise(24, "Windmill", .fullBody, unilateral: true,
                 notes: "Hinge sideways with the bell locked out overhead."),
        exercise(25, "One-Arm Clean", .fullBody, unilateral: true,
                 notes: "Swing the bell into the rack."),
        exercise(26, "Double Clean", .fullBody,
                 notes: "Clean a bell to each shoulder."),
        exercise(27, "Snatch", .fullBody, unilateral: true,
                 notes: "Swing the bell overhead in one motion."),
        exercise(28, "Clean and Press", .fullBody, unilateral: true,
                 notes: "Clean to the rack, then press."),
        exercise(29, "Clean and Jerk", .fullBody, unilateral: true,
                 notes: "Clean, then dip and drive to lockout."),
        exercise(30, "Farmer Carry", .fullBody,
                 notes: "Walk with a bell hanging at each side. Reps can stand in for lengths."),
        exercise(31, "Suitcase Carry", .fullBody, unilateral: true,
                 notes: "Walk with one bell at your side."),
        exercise(32, "Rack Carry", .fullBody,
                 notes: "Walk with the bell or bells in the rack."),
        exercise(33, "Overhead Carry", .fullBody, unilateral: true,
                 notes: "Walk with the bell locked out overhead."),
        exercise(34, "Around the Body", .fullBody,
                 notes: "Pass the bell around the waist."),
        exercise(35, "Figure 8", .fullBody,
                 notes: "Weave the bell in a figure 8 between the legs."),
        exercise(36, "Arm Bar", .fullBody, unilateral: true,
                 notes: "From the floor, spiral open with the bell locked out."),
        exercise(37, LibraryName.corkscrew, .fullBody, unilateral: true,
                 notes: "Rotational corkscrew, counted per side."),
        exercise(38, LibraryName.rowRotateHighPull, .fullBody, unilateral: true,
                 notes: "From a hinge: row, rotate, high pull, rotate back. Per side."),
        exercise(39, LibraryName.cleanToPrisonerSquat, .fullBody,
                 notes: "Clean the bell, then squat with hands behind the head. Total reps, not per side."),
        exercise(40, LibraryName.singleArmSwingSquat, .fullBody, unilateral: true,
                 notes: "One-arm swing into a squat. Per side."),
    ]
}

private func exercise(
    _ index: Int,
    _ name: String,
    _ movementType: MovementType,
    unilateral: Bool = false,
    notes: String? = nil
) -> ExerciseSeed {
    ExerciseSeed(
        id: UUID.seed("E1E0C15E", index),
        name: name,
        movementType: movementType,
        isUnilateral: unilateral,
        notes: notes,
        referenceVideoURL: nil
    )
}
