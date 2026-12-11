import Foundation

/// A library row before it is inserted into SwiftData.
struct ExerciseSeed: Equatable, Sendable, Identifiable {
    var catalogID: String
    var name: String
    var movementType: MovementType
    var isUnilateral: Bool
    var notes: String?
    var referenceVideoURL: String?

    var id: String { catalogID }
}

/// Seeded kettlebell library. Editing a row here does not rewrite an install
/// that already stored that catalog id; delete the app to reseed during development.
enum ExerciseCatalog {
    static let all: [ExerciseSeed] = fullBody + hipHinge + squat + pressRow

    static let byID: [String: ExerciseSeed] = {
        var map: [String: ExerciseSeed] = [:]
        map.reserveCapacity(all.count)
        for seed in all {
            precondition(map[seed.catalogID] == nil, "Duplicate exercise catalog id \(seed.catalogID)")
            map[seed.catalogID] = seed
        }
        return map
    }()

    static func exercise(catalogID: String) -> ExerciseSeed? {
        byID[catalogID]
    }

    private static func seed(
        _ catalogID: String,
        _ name: String,
        _ movementType: MovementType,
        unilateral: Bool,
        _ notes: String
    ) -> ExerciseSeed {
        ExerciseSeed(
            catalogID: catalogID,
            name: name,
            movementType: movementType,
            isUnilateral: unilateral,
            notes: notes,
            referenceVideoURL: nil
        )
    }

    private static let fullBody: [ExerciseSeed] = [
        seed(
            "kb.turkish-get-up",
            "Turkish Get-Up",
            .fullBody,
            unilateral: true,
            "From the floor to standing with the bell locked out overhead."
        ),
        seed(
            "kb.windmill",
            "Windmill",
            .fullBody,
            unilateral: true,
            "Lock the bell overhead and hinge toward the floor."
        ),
        seed(
            "kb.snatch",
            "Snatch",
            .fullBody,
            unilateral: true,
            "One motion from the hike to overhead lockout."
        ),
        seed(
            "kb.one-arm-clean",
            "One-Arm Clean",
            .fullBody,
            unilateral: true,
            "Hike the bell and guide it into the rack."
        ),
        seed(
            "kb.clean-and-press",
            "Clean and Press",
            .fullBody,
            unilateral: true,
            "Clean to the rack, then press overhead."
        ),
        seed(
            "kb.corkscrew",
            "Corkscrew",
            .fullBody,
            unilateral: true,
            "Single-bell rotational drill. Count one rep per side."
        ),
        seed(
            "kb.clean-to-prisoner-squat",
            "Clean to Prisoner Squat",
            .fullBody,
            unilateral: false,
            "Clean the bell, then prisoner squat. Count total reps."
        ),
        seed(
            "kb.single-arm-swing-squat",
            "Single-Arm Swing Squat",
            .fullBody,
            unilateral: true,
            "Swing the bell and squat on one arm. Count one rep per side."
        ),
        seed(
            "kb.figure-eight",
            "Figure Eight",
            .fullBody,
            unilateral: false,
            "Pass the bell through a figure eight between the legs."
        ),
        seed(
            "kb.around-the-body",
            "Around the Body",
            .fullBody,
            unilateral: false,
            "Pass the bell around the waist. Switch directions."
        ),
    ]

    private static let hipHinge: [ExerciseSeed] = [
        seed(
            "kb.two-hand-swing",
            "Two-Hand Swing",
            .hipHinge,
            unilateral: false,
            "Hinge, snap the hips, and float the bell to chest height."
        ),
        seed(
            "kb.one-arm-swing",
            "One-Arm Swing",
            .hipHinge,
            unilateral: true,
            "The same hike and hip snap, one hand at a time."
        ),
        seed(
            "kb.deadlift",
            "Deadlift",
            .hipHinge,
            unilateral: false,
            "Hinge down and stand the bell up between your feet."
        ),
        seed(
            "kb.romanian-deadlift",
            "Romanian Deadlift",
            .hipHinge,
            unilateral: false,
            "Soft knees, push the hips back, and lower the bell along the legs."
        ),
        seed(
            "kb.suitcase-deadlift",
            "Suitcase Deadlift",
            .hipHinge,
            unilateral: true,
            "Deadlift with the bell at one side, like a suitcase."
        ),
        seed(
            "kb.high-pull",
            "High Pull",
            .hipHinge,
            unilateral: true,
            "Hinge and pull, elbow high, bell close to the body."
        ),
        seed(
            "kb.slingshot",
            "Slingshot",
            .hipHinge,
            unilateral: false,
            "Swing the bell in a circle between the legs, passing it hand to hand."
        ),
    ]

    private static let squat: [ExerciseSeed] = [
        seed(
            "kb.goblet-squat",
            "Goblet Squat",
            .squatThruster,
            unilateral: false,
            "Hold the bell at the chest and sit between your hips."
        ),
        seed(
            "kb.front-squat",
            "Front Squat",
            .squatThruster,
            unilateral: false,
            "Bell in the rack. One bell works; two bells if you have them."
        ),
        seed(
            "kb.thruster",
            "Thruster",
            .squatThruster,
            unilateral: false,
            "Squat with the bell at the chest, then drive it overhead."
        ),
        seed(
            "kb.one-arm-thruster",
            "One-Arm Thruster",
            .squatThruster,
            unilateral: true,
            "The same squat-to-press with one bell in the rack."
        ),
        seed(
            "kb.overhead-squat",
            "Overhead Squat",
            .squatThruster,
            unilateral: true,
            "Hold the bell overhead and squat."
        ),
        seed(
            "kb.goblet-reverse-lunge",
            "Goblet Reverse Lunge",
            .squatThruster,
            unilateral: true,
            "Bell at the chest, step back into a lunge."
        ),
    ]

    private static let pressRow: [ExerciseSeed] = [
        seed(
            "kb.strict-press",
            "Strict Press",
            .pressRow,
            unilateral: true,
            "Press from the rack to lockout without using your legs."
        ),
        seed(
            "kb.push-press",
            "Push Press",
            .pressRow,
            unilateral: true,
            "Dip, drive, and lock the bell out overhead."
        ),
        seed(
            "kb.see-saw-press",
            "See-Saw Press",
            .pressRow,
            unilateral: false,
            "Two bells. Press one while the other comes down."
        ),
        seed(
            "kb.bottoms-up-press",
            "Bottoms-Up Press",
            .pressRow,
            unilateral: true,
            "Press with the bell balanced upside down in the rack."
        ),
        seed(
            "kb.half-kneeling-press",
            "Half-Kneeling Press",
            .pressRow,
            unilateral: true,
            "One knee down, press the bell overhead."
        ),
        seed(
            "kb.floor-press",
            "Floor Press",
            .pressRow,
            unilateral: true,
            "Lying on the floor, press the bell from the shoulder."
        ),
        seed(
            "kb.bent-over-row",
            "Bent-Over Row",
            .pressRow,
            unilateral: true,
            "Hinge and row the bell to the hip."
        ),
        seed(
            "kb.renegade-row",
            "Renegade Row",
            .pressRow,
            unilateral: true,
            "From a plank, row one bell. Two bells, or one bell and a planted hand."
        ),
        seed(
            "kb.row-rotate-high-pull",
            "Row, Rotate, High Pull, Rotate",
            .pressRow,
            unilateral: true,
            "Row plus rotation into high pull plus rotation. One sequence is one rep."
        ),
        seed(
            "kb.halo",
            "Halo",
            .pressRow,
            unilateral: false,
            "Circle the bell slowly around the head. Switch directions."
        ),
        seed(
            "kb.pullover",
            "Pullover",
            .pressRow,
            unilateral: false,
            "On your back, arc the bell from overhead down to the chest."
        ),
    ]
}
