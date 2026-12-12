import SwiftUI

struct AppDependencies: Sendable {
    var health: any HealthKitService
    var recorder: any WorkoutRecorder
    var mirror: any WorkoutMirrorLink
    var subscriptions: any SubscriptionServing
    var generator: any CircuitGenerating
    var sync: any RemoteSyncServing

    init(
        health: any HealthKitService = LiveHealthKitService(),
        mirror: (any WorkoutMirrorLink)? = nil,
        recorder: (any WorkoutRecorder)? = nil,
        subscriptions: any SubscriptionServing = UnavailableSubscriptionService(),
        generator: any CircuitGenerating = UnavailableCircuitGenerator(),
        sync: any RemoteSyncServing = UnavailableRemoteSync()
    ) {
        let resolvedMirror = mirror ?? LivePhoneMirrorLink()
        self.health = health
        self.mirror = resolvedMirror
        self.recorder = recorder ?? WatchMirroredWorkoutRecorder(
            phone: PhoneEstimateWorkoutRecorder(
                health: health,
                isSavingEnabled: { HealthSavingPreference.standard.isEnabled }
            ),
            mirror: resolvedMirror
        )
        self.subscriptions = subscriptions
        self.generator = generator
        self.sync = sync
    }
}

private struct AppDependenciesKey: EnvironmentKey {
    static let defaultValue = AppDependencies()
}

extension EnvironmentValues {
    var dependencies: AppDependencies {
        get { self[AppDependenciesKey.self] }
        set { self[AppDependenciesKey.self] = newValue }
    }
}
