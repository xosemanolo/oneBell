import Foundation
import HealthKit

/// Indoor functional strength training. PR B passes this same configuration to
/// `HKHealthStore.startWatchApp(toHandle:)`.
enum HealthWorkoutConfigurationFactory {
    static func make() -> HKWorkoutConfiguration {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .functionalStrengthTraining
        configuration.locationType = .indoor
        return configuration
    }
}

/// Phone HealthKit writer. Creating it does not prompt. Authorization is requested
/// by `WorkoutRecorder` or Settings.
final class LiveHealthKitService: HealthKitService, @unchecked Sendable {
    private let store = HKHealthStore()

    func availability() async -> HealthAvailability {
        HKHealthStore.isHealthDataAvailable() ? .available : .unavailable
    }

    func authorizationState() async -> HealthAuthorizationState {
        guard HKHealthStore.isHealthDataAvailable() else { return .unavailable }
        switch store.authorizationStatus(for: HKObjectType.workoutType()) {
        case .notDetermined:
            return .notDetermined
        case .sharingAuthorized:
            return .authorized
        case .sharingDenied:
            return .denied
        @unknown default:
            return .denied
        }
    }

    func requestAuthorization() async -> HealthAuthorizationState {
        guard HKHealthStore.isHealthDataAvailable() else { return .unavailable }
        do {
            try await store.requestAuthorization(toShare: Self.shareTypes, read: Self.readTypes)
        } catch {
            return await authorizationState()
        }
        return await authorizationState()
    }

    func latestBodyMassKilograms() async -> Double? {
        guard HKHealthStore.isHealthDataAvailable() else { return nil }
        let type = HKQuantityType(.bodyMass)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                let kilograms = (samples?.first as? HKQuantitySample)?
                    .quantity
                    .doubleValue(for: .gramUnit(with: .kilo))
                if let kilograms, kilograms > 0 {
                    continuation.resume(returning: kilograms)
                } else {
                    continuation.resume(returning: nil)
                }
            }
            store.execute(query)
        }
    }

    func saveEstimatedWorkout(_ draft: HealthWorkoutDraft) async throws -> UUID {
        let configuration = HealthWorkoutConfigurationFactory.make()
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())
        let end = draft.end > draft.start ? draft.end : draft.start.addingTimeInterval(1)
        try await builder.beginCollection(at: draft.start)
        let energy = HKQuantity(unit: .kilocalorie(), doubleValue: max(0, draft.estimatedKilocalories))
        let sample = HKCumulativeQuantitySample(
            type: HKQuantityType(.activeEnergyBurned),
            quantity: energy,
            start: draft.start,
            end: end
        )
        try await builder.addSamples([sample])
        try await builder.addMetadata([
            HKMetadataKeyWorkoutBrandName: draft.metadata.brandName,
            HealthMetadata.circuitNameKey: draft.metadata.circuitName,
            HealthMetadata.roundsKey: NSNumber(value: draft.metadata.roundsCompleted),
            HealthMetadata.energyEstimatedKey: NSNumber(value: draft.metadata.energyIsEstimated),
        ])
        try await builder.endCollection(at: end)
        guard let workout = try await builder.finishWorkout() else {
            throw HealthKitServiceError.workoutNotSaved
        }
        return workout.uuid
    }

    func heartRate(from start: Date, to end: Date) async -> HeartRateSummary? {
        guard HKHealthStore.isHealthDataAvailable(), end > start else { return nil }
        let type = HKQuantityType(.heartRate)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let unit = HKUnit.count().unitDivided(by: .minute())
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: [.discreteAverage, .discreteMax]
            ) { _, statistics, _ in
                guard
                    let average = statistics?.averageQuantity()?.doubleValue(for: unit),
                    let maximum = statistics?.maximumQuantity()?.doubleValue(for: unit)
                else {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(returning: HeartRateSummary(averageBPM: average, maxBPM: maximum))
            }
            store.execute(query)
        }
    }

    private static var shareTypes: Set<HKSampleType> {
        [HKObjectType.workoutType(), HKQuantityType(.activeEnergyBurned)]
    }

    private static var readTypes: Set<HKObjectType> {
        [HKQuantityType(.bodyMass), HKQuantityType(.heartRate)]
    }
}

enum HealthKitServiceError: Error {
    /// `HKWorkoutBuilder.finishWorkout()` returned nil on this SDK.
    case workoutNotSaved
}
