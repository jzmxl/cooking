import RecipeEngine
import SwiftUI

@main struct CookalongApp: App {
    @State private var store: Store
    @State private var kitchen = Kitchen()
    private let demo: String?

    init() {
        let a = ProcessInfo.processInfo.arguments
        demo = a.firstIndex(of: "-demo").flatMap { $0 + 1 < a.count ? a[$0 + 1] : nil }
        _store = State(initialValue: demo == nil ? Store() : Demo.store(empty: demo == "empty"))
    }
    var body: some Scene {
        WindowGroup {
            Group { if let demo { DemoScreen(name: demo) } else { HomeView() } }
                .environment(store).environment(kitchen)
                .tint(Look.amber).preferredColorScheme(.dark)
        }
    }
}
