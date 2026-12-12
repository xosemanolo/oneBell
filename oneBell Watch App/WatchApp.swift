import HealthKit
import SwiftUI
import WatchKit

@main
struct OneBellWatchApp: App {
    @WKApplicationDelegateAdaptor(WatchAppDelegate.self) private var delegate
    @StateObject private var model = WatchWorkoutModel()

    var body: some Scene {
        WindowGroup {
            WatchWorkoutView(model: model)
                .onAppear {
                    delegate.attach(model)
                }
        }
    }
}

final class WatchAppDelegate: NSObject, WKApplicationDelegate {
    private var model: WatchWorkoutModel?

    func attach(_ model: WatchWorkoutModel) {
        self.model = model
    }

    func handle(_ workoutConfiguration: HKWorkoutConfiguration) {
        let model = model
        Task { @MainActor in
            await model?.start(workoutConfiguration)
        }
    }
}
