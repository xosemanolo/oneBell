import SwiftUI

struct AppDependencies: Sendable {
    var health: any HealthStoreServing
    var subscriptions: any SubscriptionServing
    var generator: any CircuitGenerating
    var sync: any RemoteSyncServing

    init(
        health: any HealthStoreServing = UnavailableHealthStore(),
        subscriptions: any SubscriptionServing = UnavailableSubscriptionService(),
        generator: any CircuitGenerating = UnavailableCircuitGenerator(),
        sync: any RemoteSyncServing = UnavailableRemoteSync()
    ) {
        self.health = health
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
