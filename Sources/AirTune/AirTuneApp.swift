import SwiftUI
import AppKit

@main
struct AirTuneApp: App {
    @StateObject private var monitor = SystemMonitor()
    @StateObject private var engine = TweakEngine()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("AirTune") {
            ContentView()
                .environmentObject(monitor)
                .environmentObject(engine)
                .frame(minWidth: 780, minHeight: 540)
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 900, height: 640)
    }
}
