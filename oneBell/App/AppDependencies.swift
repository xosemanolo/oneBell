import SwiftUI

struct AppDependencies: Sendable {
    var health: any HealthKitService
    var recorder: any WorkoutRecorder
    var subscriptions: any SubscriptionServing
    var generator: any CircuitGenerating
    var sync: any RemoteSyncServing

    init(
        health: any HealthKitService = LiveHealthKitService(),
        recorder: (any WorkoutRecorder)? = nil,
        subscriptions: any SubscriptionServing = UnavailableSubscriptionService(),
        generator: any CircuitGenerating = UnavailableCircuitGenerator(),
        sync: any RemoteSyncServing = UnavailableRemoteSync()
    ) {
        self.health = health
        self.recorder = recorder ?? PhoneEstimateWorkoutRecorder(
            health: health,
            isSavingEnabled: { HealthSavingPreference.standard.isEnabled }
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
