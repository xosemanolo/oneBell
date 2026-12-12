import Foundation
import HealthKit

/// Receives the mirrored Watch session and forwards Done, pause, resume, and End.
final class LivePhoneMirrorLink: NSObject, WorkoutMirrorLink, HKWorkoutSessionDelegate, @unchecked Sendable {
    private let store = HKHealthStore()
    private let lock = NSLock()
    private var session: HKWorkoutSession?
    private var active = false
    private var control: (@Sendable (WorkoutMirrorCommand) -> Void)?
    private var heart = HeartRateAccumulator()
    private var kilocalories: Double?
    private var workoutID: UUID?

    override init() {
        super.init()
        store.workoutSessionMirroringStartHandler = { [weak self] mirrored in
            guard let self else { return }
            mirrored.delegate = self
            self.lock.lock()
            self.session = mirrored
            self.active = true
            self.lock.unlock()
        }
    }

    func activate() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else { return false }
        do {
            try await store.startWatchApp(toHandle: HealthWorkoutConfigurationFactory.make())
            lock.lock()
            active = true
            lock.unlock()
            return true
        } catch {
            return false
        }
    }

    func isActive() async -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return active
    }

    func send(_ message: WorkoutMirrorMessage) async -> Bool {
        guard let data = try? message.encoded() else { return false }
        let session = currentSession()
        guard let session else { return false }
        do {
            try await session.sendToRemoteWorkoutSession(data: data)
            return true
        } catch {
            return false
        }
    }

    func setControlHandler(_ handler: @escaping @Sendable (WorkoutMirrorCommand) -> Void) async {
        lock.lock()
        control = handler
        lock.unlock()
    }

    func healthSnapshot() async -> WatchHealthSnapshot? {
        lock.lock()
        defer { lock.unlock() }
        guard active else { return nil }
        return WatchHealthSnapshot(
            workoutID: workoutID,
            kilocalories: kilocalories,
            averageHeartRateBPM: heart.average,
            maxHeartRateBPM: heart.max
        )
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
        switch message {
        case .heartRate(let bpm):
            lock.lock()
            heart.add(bpm)
            lock.unlock()
        case .energy(let value):
            lock.lock()
            kilocalories = value
            lock.unlock()
        case .workoutSaved(let id):
            lock.lock()
            workoutID = id
            lock.unlock()
        default:
            if let command = WorkoutMirrorCoordinator.command(for: message) {
                let handler = currentControl()
                handler?(command)
            }
        }
    }

    private func currentSession() -> HKWorkoutSession? {
        lock.lock()
        defer { lock.unlock() }
        return session
    }

    private func currentControl() -> (@Sendable (WorkoutMirrorCommand) -> Void)? {
        lock.lock()
        defer { lock.unlock() }
        return control
    }
}
