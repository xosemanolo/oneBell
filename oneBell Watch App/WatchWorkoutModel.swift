import Foundation
import HealthKit

@MainActor
final class WatchWorkoutModel: ObservableObject {
    @Published private(set) var display = WatchDisplayState()
    private let session: any WatchSessionControlling
    private var started = false
    private var reportedSave = false

    init(session: any WatchSessionControlling = LiveWatchSession()) {
        self.session = session
    }

    func start(_ configuration: HKWorkoutConfiguration) async {
        guard !started else { return }
        started = true
        await session.start(configuration) { [weak self] message in
            Task { @MainActor in
                await self?.apply(message)
            }
        }
    }

    func apply(_ message: WorkoutMirrorMessage) async {
        if case .end = message {
            display = display.applying(message)
            await finishAndReport()
            return
        }
        display = display.applying(message)
    }

    func done() {
        Task { await session.send(.done) }
    }

    func togglePause() {
        let message: WorkoutMirrorMessage = display.isPaused ? .resume : .pause
        Task { await session.send(message) }
    }

    func end() {
        Task {
            await session.send(.end)
            await finishAndReport()
        }
    }

    private func finishAndReport() async {
        guard !reportedSave else { return }
        guard let id = await session.finishWorkout() else { return }
        reportedSave = true
        await session.send(.workoutSaved(id: id))
    }
}
