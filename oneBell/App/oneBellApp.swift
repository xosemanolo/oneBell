import SwiftData
import SwiftUI

@main
struct oneBellApp: App {
    private let container: ModelContainer
    private let dependencies: AppDependencies

    init() {
        #if DEBUG
        OneBellFont.assertRegistered()
        #endif
        OneBellTheme.applyChrome()
        container = ModelContainerFactory.makePersistent()
        dependencies = AppDependencies()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.dependencies, dependencies)
                .modelContainer(container)
                .tint(Color.oneBellPrimary)
                .preferredColorScheme(.light)
        }
    }
}
