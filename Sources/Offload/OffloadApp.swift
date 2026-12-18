import SwiftUI
import AppKit

@main
struct OffloadApp: App {
    init() {
        // `--selftest` runs headless on a temp folder: exit before any
        // activation or window (SelfTest cleans up before returning).
        if CommandLine.arguments.contains("--selftest") {
            exit(SelfTest.run())
        }
        // `swift run` launches a bare executable — no bundle, so macOS
        // defaults it to background-only and the window stays invisible.
        // Register as a regular app so the window shows and gets focus.
        NSApplication.shared.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        // Snapshot mode (env-gated; no-op unless the OFFLOAD_SNAPSHOT_* vars are set).
        Snapshot.start()
    }

    var body: some Scene {
        WindowGroup {
            WizardShell()
                .frame(width: 760, height: 560)
        }
        .windowResizability(.contentSize)
    }
}