import SwiftUI

/// Composition root for services that are not SwiftData.
/// Features read this from the environment. They do not construct HealthKit,
/// StoreKit, or the generator themselves.
struct AppDependencies: Sendable {
    var health: any HealthStoring
    var subscriptions: any SubscriptionProviding
    var generator: any CircuitGenerating
    var remoteSync: any RemoteSyncing

    static let live = AppDependencies(
        health: UnavailableHealthStore(),
        subscriptions: FreeTierSubscription(),
        generator: UnavailableCircuitGenerator(),
        remoteSync: NoRemoteSync()
    )
}

private struct AppDependenciesKey: EnvironmentKey {
    static let defaultValue = AppDependencies.live
}

extension EnvironmentValues {
    var appDependencies: AppDependencies {
        get { self[AppDependenciesKey.self] }
        set { self[AppDependenciesKey.self] = newValue }
    }
}
