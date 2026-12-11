import SwiftData
import SwiftUI

@main
struct OneBellApp: App {
    private let container: ModelContainer
    private let dependencies = AppDependencies.live

    init() {
        do {
            let container = try ModelContainerFactory.makePersistent()
            try SeedLibrary.seedIfNeeded(in: container.mainContext)
            self.container = container
        } catch {
            fatalError("oneBell could not open its local store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.appDependencies, dependencies)
        }
        .modelContainer(container)
    }
}
