import SwiftData
import SwiftUI

@MainActor
enum PreviewStore {
    static let container: ModelContainer = {
        do {
            let container = try ModelContainerFactory.make(inMemory: true)
            try SeedService.seedIfNeeded(in: container.mainContext)
            return container
        } catch {
            fatalError("Preview store failed: \(error)")
        }
    }()
}

#Preview("App") {
    RootView()
        .environment(\.dependencies, AppDependencies())
        .modelContainer(PreviewStore.container)
}
