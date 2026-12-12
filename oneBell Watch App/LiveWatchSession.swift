import Foundation
import HealthKit

final class LiveWatchSession: NSObject, WatchSessionControlling, HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate {
    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var onMessage: (@Sendable (WorkoutMirrorMessage) -> Void)?
    private var finished = false
    private let heartUnit = HKUnit.count().unitDivided(by: .minute())

    func start(
        _ configuration: HKWorkoutConfiguration,
        onMessage: @escaping @Sendable (WorkoutMirrorMessage) -> Void
    ) async {
        self.onMessage = onMessage
        do {
            try await store.requestAuthorization(toShare: Self.shareTypes, read: Self.readTypes)
            let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
            let builder = session.associatedWorkoutBuilder()
            builder.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: configuration)
            session.delegate = self
            builder.delegate = self
            self.session = session
            self.builder = builder
            let start = Date()
            session.startActivity(with: start)
            try await builder.beginCollection(at: start)
            try await session.startMirroringToCompanionDevice()
        } catch {
            self.session = nil
            self.builder = nil
        }
    }

    func send(_ message: WorkoutMirrorMessage) async {
        guard let session, let data = try? message.encoded() else { return }
        try? await session.sendToRemoteWorkoutSession(data: data)
    }

    func finishWorkout() async -> UUID? {
        guard !finished, let session, let builder else { return nil }
        finished = true
        session.end()
        do {
            try await builder.endCollection(at: Date())
            guard let workout = try await builder.finishWorkout() else { return nil }
            return workout.uuid
        } catch {
            return nil
        }
    }

    func workoutSession(
        _ workoutSession: HKWorkoutSession,
        didChangeTo toState: HKWorkoutSessionState,
        from fromState: HKWorkoutSessionState,
        date: Date
    ) {}

    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {}

    func workoutSession(_ workoutSession: HKWorkoutSession, didReceiveDataFromRemoteWorkoutSession data: Data) {
        guard let message = try? WorkoutMirrorMessage.decode(data) else { return }
        onMessage?(message)
    }

    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        let heartType = HKQuantityType(.heartRate)
        let energyType = HKQuantityType(.activeEnergyBurned)
        if collectedTypes.contains(heartType),
           let bpm = workoutBuilder.statistics(for: heartType)?.mostRecentQuantity()?.doubleValue(for: heartUnit) {
            let message = WorkoutMirrorMessage.heartRate(bpm: bpm)
            onMessage?(message)
            Task { await send(message) }
        }
        if collectedTypes.contains(energyType),
           let kcal = workoutBuilder.statistics(for: energyType)?.sumQuantity()?.doubleValue(for: .kilocalorie()) {
            let message = WorkoutMirrorMessage.energy(kilocalories: kcal)
            onMessage?(message)
            Task { await send(message) }
        }
    }

    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    private static var shareTypes: Set<HKSampleType> {
        [HKObjectType.workoutType(), HKQuantityType(.activeEnergyBurned)]
    }

    private static var readTypes: Set<HKObjectType> {
        [HKQuantityType(.heartRate), HKQuantityType(.activeEnergyBurned)]
    }
}
