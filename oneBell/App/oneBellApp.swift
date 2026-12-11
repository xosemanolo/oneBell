import SwiftData
import SwiftUI

@main
struct oneBellApp: App {
    private let container = ModelContainerFactory.makePersistent()
    private let dependencies = AppDependencies()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.dependencies, dependencies)
                .modelContainer(container)
        }
    }
}
