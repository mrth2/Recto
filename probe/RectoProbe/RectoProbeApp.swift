import SwiftUI

@main
struct RectoProbeApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(width: 800, height: 600)
        }
        .windowResizability(.contentSize)
    }
}
