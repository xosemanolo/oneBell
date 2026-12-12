import Foundation
import HealthKit

/// Indoor functional strength training. The phone passes this to
/// `HKHealthStore.startWatchApp(toHandle:)`, and the Watch builds its session from it.
enum HealthWorkoutConfigurationFactory {
    static func make() -> HKWorkoutConfiguration {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .functionalStrengthTraining
        configuration.locationType = .indoor
        return configuration
    }
}
