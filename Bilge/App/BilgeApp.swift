import SwiftUI

@main
struct BilgeApp: App {
    @StateObject private var app: AppModel

    init() {
        let isUITest = ProcessInfo.processInfo.arguments.contains("-uitest")
        _app = StateObject(wrappedValue: AppModel(environment: isUITest ? .uiTest() : .live()))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .environmentObject(app.settings)
        }
    }
}
