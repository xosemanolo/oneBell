import Foundation

/// Applies Watch commands to the phone session and publishes the new state.
/// The phone stays the controller: Done on the Watch asks the phone to advance.
/// HealthKit calls the control handler off the main actor; `apply` always runs there.
@MainActor
final class PhoneMirrorBridge: @unchecked Sendable {
    private let mirror: any WorkoutMirrorLink
    var session: WorkoutSession?
    private var lastSent: WorkoutMirrorMessage?

    init(mirror: any WorkoutMirrorLink) {
        self.mirror = mirror
    }

    func install() async {
        await mirror.setControlHandler { [weak self] command in
            Task { @MainActor in
                await self?.apply(command)
            }
        }
    }

    func apply(_ command: WorkoutMirrorCommand) async {
        guard let session else { return }
        switch command {
        case .done:
            guard !session.isFinished else { return }
            if session.showsRest {
                session.skipRest()
            } else {
                _ = session.done()
            }
        case .pause:
            guard !session.isPaused, !session.isFinished else { return }
            session.pause()
        case .resume:
            guard session.isPaused else { return }
            session.resume()
        case .end:
            guard !session.isFinished else { return }
            session.endEarly()
        }
        await publish()
    }

    func publish() async {
        guard await mirror.isActive(), let session else { return }
        let message = session.mirrorMessage()
        guard message != lastSent else { return }
        if await mirror.send(message) {
            lastSent = message
        }
    }
}
