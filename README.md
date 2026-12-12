# oneBell

oneBell is a phone-first kettlebell app for home training with one or two bells. You build a short circuit, run it from a floor-readable player, and log the session with the bell you used. There is no backend, no Watch app, and no third-party dependencies.

The app targets **iOS 17** and is written in **SwiftUI** with **SwiftData**.

## Open and run

You need Xcode 16 or later (a current Xcode is fine). The project uses synchronized folders, which Xcode 16 introduced. The deployment target is still iOS 17, so it runs on an iOS 17 simulator or device.

1. Open `oneBell.xcodeproj`.
2. Select the **oneBell** scheme and an iPhone simulator.
3. Run. The Circuits tab shows **Home Circuit**. Tap **+** for a new circuit, or open one and tap **Edit**. Name, rounds, rest, and exercises are a draft until you tap **Save**. **Start workout** stays pinned at the bottom.
4. The bundle id is the placeholder `com.example.onebell` (tests use `com.example.onebell.tests`). Change both in the target's Signing & Capabilities before you ship. A simulator run does not need a development team. A device build does: pick your team when Xcode asks.

Tests live in the **oneBell** scheme. Use Product > Test, or:

```sh
xcodebuild test -scheme oneBell -destination 'platform=iOS Simulator,name=iPhone 16'
```

Match the destination to a simulator you have installed.

The store is created on first launch and seeded only when it has no exercises. Deleting the sample circuit does not bring it back. If a later model change crashes launch, delete the app from the simulator and run again.

New Swift files dropped into `oneBell/` or `oneBellTests/` are picked up by the synchronized folders. You do not edit the project file to add them.

## What you should see

| Tab | Screen |
| --- | --- |
| Circuits | The seeded Home Circuit, marked Sample |
| Circuit detail | 3 rounds, 60 seconds rest, five exercises with reps |
| Start workout | One exercise at a time: name, reps, per side, round, next up, and a large Done button. Rest is between rounds only |
| History | Saved workouts, including a partial log if you end early. Open a row for reps by round and bell weight |

## Architecture

SwiftUI screens read and write **SwiftData** on the phone. That store is the source of truth. Anything that is not the local database talks in **snapshots** (`ExerciseSnapshot`, `CircuitSnapshot`, `WorkoutLogSnapshot`), which are plain `Codable` values. StoreKit, the circuit generator, and a future backend can be added by implementing the protocols below. The screens and the SwiftData models do not need to change to do that.

| Protocol | Role today | Later implementation |
| --- | --- | --- |
| `WorkoutLogging` | `SwiftDataWorkoutLogStore` records a finished session | The player calls `record` when a workout ends. Lists on screen keep using `@Query` so they stay live |
| `HealthKitService` / `WorkoutRecorder` | The phone saves an estimated workout. A paired Watch with the app installed mirrors the session and is the only Health writer | StoreKit is still separate. Without a Watch, the phone estimate stays |
| `SubscriptionServing` | Free tier. Monthly product placeholder is `$9.99`, id `com.example.onebell.plus.monthly` | StoreKit 2. Free stays unlimited own circuits and logging. Plus is generated circuits, Health-aware planning, and insights |
| `CircuitGenerating` | Throws `ServiceUnavailable` | Rules-based generator. It returns a `CircuitSnapshot` the app can save |
| `RemoteSyncServing` | Throws `ServiceUnavailable` | Optional backend. Not required for the product |

`AppDependencies` is injected through the SwiftUI environment. StoreKit, the generator, and remote sync are still stubs. HealthKit is linked. The app asks to save workouts the first time you save one, or when you turn on **Save workouts to Apple Health** in History settings. It does not ask at launch. If Health is denied or unavailable, the workout still goes to History. The SwiftData store is local only (`cloudKitDatabase: .none`).

Views are grouped by feature. Models do not import SwiftUI. Service protocols do not import SwiftData.

## Folder layout

```
oneBell.xcodeproj          Shared scheme oneBell, app + unit tests
oneBell/
  App/                     Entry point, tabs, dependency injection
  Models/                  SwiftData models, bell weight, snapshots
  Features/
    Circuits/              List and detail
    Player/                Floor player. `WorkoutSession` is the state machine; the view only draws it
    History/               Saved workouts
    Health/                Settings toggle for Apple Health
  Services/
    Library/               Seeded movements and Home Circuit
    Persistence/           Model container and first-launch seed
    Logging/               WorkoutLogging + SwiftData implementation
    Exercises/             ExerciseStoring; duplicate names are rejected here
    Circuits/              Circuit drafts: save, duplicate, and delete
    Health/                HealthKitService and the phone workout recorder
    Subscriptions/         SubscriptionServing and the Plus placeholder
    Generator/             CircuitGenerating
    Sync/                  RemoteSyncServing
  Resources/               Accent color and app icon
oneBellTests/              Library, formatting, service seams, SwiftData store
```

## Data model

Ordering is an integer `sortOrder` on the join, not the order of a SwiftData array. Read `orderedSteps` and `orderedResults`.

- **Exercise** — name, movement pattern, unilateral flag, optional notes, optional reference video URL, `isCustom`. Names are unique when compared case-insensitively with surrounding whitespace ignored. `SwiftDataExerciseStore` enforces that on create and rename. A SwiftData unique constraint is not used on the name, because that upserts the existing row instead of rejecting the new one. The video field is for a later Instagram link. The library leaves it empty. Movement patterns are arm / press–row, squat / thruster, hip hinge / swing, and full body.
- **Circuit** — name, rounds, rest between rounds (seconds), notes, and whether it was seeded.
- **CircuitExercise** — the ordered slot: which exercise, and the target reps for each round. Unilateral exercises count those reps **per side**.
- **WorkoutLog** — date, snapshotted circuit name, rounds completed, duration, and an optional bell weight (value plus kg or lb, not converted). `didRecordWeight` is false when the session had no single weight. `healthWorkoutID` is an optional Apple Health workout id, nil until a save succeeds, so older stores keep opening. The link to `Circuit` is optional and uses a nullify delete rule, so deleting a circuit keeps the log.
- **ExerciseResult** — snapshotted exercise name, target reps, unilateral flag, `repsByRound` (one entry per round, same per-side rule as the prescription), and an optional bell weight for that exercise. Deleting a log deletes its results.

`BellWeight` is the value type used when recording. `16 kg` and `53 lb` stay in the unit they were logged in.

## Seed data

`ExerciseLibrary.swift` is the starter list: swings, deadlifts, squats, presses, rows, halos, cleans, snatches, get-ups, windmills, carries, and the five moves in the sample circuit. Library rows are not custom. People will add their own later (`isCustom`).

**Home Circuit** is the sample session: 3 rounds, 60 seconds between rounds, about 30 minutes. The rest interval is a default in `SampleCircuits.swift`.

| Order | Exercise | Reps |
| --- | --- | --- |
| 1 | Corkscrew | 10/side |
| 2 | Thruster | 10 |
| 3 | Row, Rotate, High Pull, Rotate | 10/side |
| 4 | Clean to Prisoner Squat | 10 |
| 5 | Single-Arm Swing Squat | 10/side |

Stable ids (`UUID.seed`) are used for the seeded rows so a future migration can recognize them.

## Workout player

`WorkoutSession` is a UI-free `@Observable` model. Time comes from a `SessionClock` (`SystemSessionClock` in the app, `ManualClock` in tests), so rest and elapsed time are date differences rather than counted ticks.

- One exercise at a time. **Done** stores the stepper value in `repsByRound`, starting from the target.
- Rest runs after the last exercise of a round, for the circuit's rest seconds, except after the final round. Skip rest or add 15 seconds. At zero the next round starts with a haptic and a short system sound.
- Pause freezes elapsed time and any rest that is in progress. The screen stays awake until you leave the player.
- **End** asks you to save a partial log or discard it. Finishing the circuit shows a summary, then **Save** writes the `WorkoutLog` and opens History.
- Bell weight is per exercise, prefilled from that exercise's most recent log, and can be left blank. The player does not write to Apple Health.

## Not in this pass

- Creating or editing circuits and custom exercises
- Apple Health
- The StoreKit purchase flow
- The rules-based generator
- A backend
- Apple Watch

## Tests

Unit tests cover the library and the Home Circuit prescription, rep and weight formatting, the service stubs, seeding, step order, duplicate exercise names, workout logs, and the player session: round order, rest only between rounds, skip rest, +15 seconds, pause, rep edits, early end, and weight prefill from the latest log. They are iOS unit tests hosted in the app, because the SwiftData models live in the app target.
