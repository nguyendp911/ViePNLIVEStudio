import SwiftUI

@main struct ViePNLiveApp: App {
    @StateObject private var studio = StudioController()
    @Environment(\.scenePhase) private var scenePhase
    var body: some SwiftUI.Scene {
        WindowGroup {
            StudioView(studio: studio)
                .preferredColorScheme(.dark)
                .task { await studio.prepare() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .background { Task { await studio.background() } }
                    else if phase == .active { Task { await studio.prepare() } }
                }
        }
    }
}
