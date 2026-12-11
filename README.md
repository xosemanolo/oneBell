# oneBell

oneBell is a phone-first kettlebell app for training at home with one or two bells. You build a short circuit, run it from the floor, and the app logs the session with the bell you used.

This repository is the first skeleton: a SwiftUI app you can open in Xcode, the local data model, a seeded exercise library, one sample circuit, and placeholder screens for the workout player and history. There is no backend and no third-party dependency.

## Requirements

- Xcode 16 or newer (the project uses synchronized folders, `objectVersion` 77)
- iOS 17 or newer

The deployment target is iOS 17. The run destination is iPhone. There is no Watch target.

## Open and run

1. Open `oneBell.xcodeproj`.
2. Select the **oneBell** scheme and an iPhone simulator.
3. Run. The Circuits tab shows **Floor Five**. Open it to see the five moves, then tap **Start workout** for the player placeholder. History is empty until a workout is logged.
4. Run tests with Product > Test (⌘U). The test target is `oneBellTests`.

The bundle id is the placeholder `com.example.onebell`. Change it in the oneBell target's Signing & Capabilities (or build settings) before you ship. The StoreKit product id lives in `SubscriptionCatalog.monthlyProductID` and should change with it.

Simulator builds can sign to run locally. For a physical iPhone, select your development team on the oneBell target.

`project.yml` describes the same targets for [XcodeGen](https://github.com/yonaskolb/XcodeGen). The checked-in `oneBell.xcodeproj` is the project to open. Regenerating with XcodeGen replaces that project file, so treat `project.yml` as a backup spec.

## Folder layout

```
oneBell.xcodeproj          App and unit-test targets, shared scheme
oneBell/
  App/                     Entry point, tabs, composition root
  Models/                  SwiftData models and value types
  Features/
    Circuits/              List and detail
    Player/                Floor-player placeholder
    History/               Log list placeholder
    Shared/                Labels shared by those screens
  Services/
    Persistence/           Store, catalog, seeding, saving a circuit draft
    Health/                HealthKit seam
    Subscriptions/         StoreKit seam
    Generator/             Circuit-generator seam
    Sync/                  Possible future backend seam
  Resources/               Accent color and app icon
oneBellTests/              Model, catalog, and formatting tests
```

Xcode 16 synchronized groups compile whatever is inside `oneBell/` and `oneBellTests/`. A new Swift file in those folders is part of the target without a project-file edit.

## Architecture

SwiftData on the phone is the source of truth. Screens read circuits and logs with `@Query`. They do not talk to HealthKit, StoreKit, or a generator directly.

`AppDependencies` is the composition root, injected through the SwiftUI environment:

| Protocol | Today | Later |
| --- | --- | --- |
| `HealthStoring` | `UnavailableHealthStore` | HealthKit. Writes `WorkoutLogSnapshot`, reads cardio / heart rate / energy. Add the HealthKit capability plus `NSHealthShareUsageDescription` and `NSHealthUpdateUsageDescription`. |
| `SubscriptionProviding` | `FreeTierSubscription` (no paid entitlements) | StoreKit 2, $9.99/month, verified on device. |
| `CircuitGenerating` | `UnavailableCircuitGenerator` | Rules-based generator. It returns a `CircuitDraft` of catalog ids. |
| `RemoteSyncing` | `NoRemoteSync` (`isEnabled == false`) | A backend, if one ever exists. |

Own circuits and workout logs are free. `Entitlement` is only the paid set: generated circuits, Health-aware planning, and insights.

`CircuitBuilder.insert` is the one path that turns a `CircuitDraft` into SwiftData models. The seeder uses it for Floor Five. A future generator can return a draft and call the same builder, without the generator knowing about `ModelContext` until that call.

`WorkoutLog.makeSnapshot()` is the value HealthKit (and a future sync client) should take. Those layers do not receive SwiftData models.

CloudKit sync on the SwiftData store is off (`cloudKitDatabase: .none`).

## Data model

- **Exercise** — name, movement type (`Arm / Press-Row`, `Squat / Thruster`, `Hip Hinge / Swing`, `Full Body`), `isUnilateral` for per-side reps, optional notes, optional reference video URL (a string, so an Instagram link can be stored later), `isCustom`. `catalogID` is unique: library slugs such as `kb.snatch`, or a UUID for a move you add.
- **Circuit** — name, rounds, rest between rounds (seconds), notes, `isCustom`. Steps are a cascade relationship.
- **CircuitExercise** — joins a circuit to an exercise with `targetReps` and a `position`. Position is the order. SwiftData does not keep array order on its own.
- **WorkoutLog** — date, optional circuit, bell weight (value plus kg/lb), rounds completed, rounds that were planned, duration, and per-exercise results. Deleting a circuit nullifies the relationship and keeps the log. The log also stores `circuitName` and `circuitCatalogID`.
- **ExerciseResult** — position, names and catalog id copied at log time, target reps, completed reps, and the unilateral flag. `completedReps` is against the per-round target (per side when unilateral). Rounds stay on the log. Deleting a log deletes its results.

`BellWeight` converts with the international pound (0.45359237 kg). Snapshots always use kilograms.

## Seed data

First launch inserts the library and **Floor Five** when those catalog ids are missing. A later launch does not overwrite edits. During development, delete the app to reseed.

Floor Five is 3 rounds, 60 seconds between rounds, 10 reps each:

1. Corkscrew — 10/side
2. Thruster — 10
3. Row, Rotate, High Pull, Rotate — 10/side (row plus rotation into high pull plus rotation)
4. Clean to Prisoner Squat — 10
5. Single-Arm Swing Squat — 10/side

The library is 34 moves. It includes Turkish get-up, halo, windmill, two-hand and one-arm swings, goblet squat, clean, strict press, push press, snatch, bent-over row, and the other rows, hinges, and squats in `ExerciseCatalog`. Reference video URLs are empty until you add them on a catalog row.

The 60 second rest is a starting default so the circuit has a complete shape. The routine itself is the moves, the reps, and the three rounds.

## Tests

`oneBellTests` covers:

- Catalog ids are unique, every movement type is used, and the starter names are present
- Floor Five's order, reps, and per-side flags
- Seeding once, and seeding again without duplicating or clobbering edits
- A custom exercise can keep a video URL
- `CircuitBuilder` writes a draft and rejects unknown exercises and duplicate ids
- Recording a log snapshots the circuit, stores partial reps, rejects a bad rep count, and survives deletion of the circuit
- Kilogram / pound conversion and the short labels

## Not in this pass

The floor player does not advance exercises, time rounds, or write a log yet. There is no circuit editor. HealthKit, StoreKit, and the rules generator are protocols and stubs only.
