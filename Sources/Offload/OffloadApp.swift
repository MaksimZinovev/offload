import SwiftUI
import AppKit

@main
struct OffloadApp: App {
    /// One model per app, so the Wizard menu acts on the same state as the
    /// window. Created in init after the --selftest exit: its init starts
    /// the real device browser when real mode is on, and --selftest must
    /// stay headless.
    @StateObject private var model: WizardModel

    init() {
        #if !OFFLOAD_APP_STORE
        // `--selftest` runs headless on a temp folder: exit before any
        // activation or window (SelfTest cleans up before returning).
        if CommandLine.arguments.contains("--selftest") {
            exit(SelfTest.run())
        }
        #endif
        // `swift run` launches a bare executable — no bundle, so macOS
        // defaults it to background-only and the window stays invisible.
        // Register as a regular app so the window shows and gets focus.
        NSApplication.shared.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        #if !OFFLOAD_APP_STORE
        // Snapshot mode (env-gated; no-op unless the OFFLOAD_SNAPSHOT_* vars are set).
        Snapshot.start()
        #endif
        _model = StateObject(wrappedValue: WizardModel())
    }

    var body: some Scene {
        WindowGroup {
            WizardShell(model: model)
                // idealWidth/idealHeight keep the first launch at 760x560:
                // .windowResizability(.contentMinSize) opens at the content's
                // ideal size, which the layout alone makes larger.
                .frame(minWidth: Metric.windowMinWidth, idealWidth: Metric.windowMinWidth,
                       minHeight: Metric.windowMinHeight, idealHeight: Metric.windowMinHeight)
        }
        .defaultSize(width: Metric.windowMinWidth, height: Metric.windowMinHeight)
        .windowResizability(.contentMinSize)
        .commands {
            WizardCommands(model: model)
            #if OFFLOAD_APP_STORE
            CommandGroup(after: .appInfo) {
                if let policy = URL(string: "https://maksimzinovev.github.io/offload/privacy/") {
                    Link("Privacy Policy", destination: policy)
                }
            }
            #endif
        }
    }
}

/// The Wizard menu: Back, Continue, Export More, Refresh, Export with their
/// shortcuts. Items stay visible and disable from the same model gates the
/// footer uses; the primary item's gate is `primaryEnabled`.
struct WizardCommands: Commands {
    @ObservedObject var model: WizardModel

    var body: some Commands {
        CommandMenu("Wizard") {
            Button("Back") { model.back() }
                .keyboardShortcut("[", modifiers: .command)
                .disabled(!model.canGoBack)
            Button("Continue") { model.next() }
                .keyboardShortcut("]", modifiers: .command)
                .disabled(model.step == .confirm || !model.primaryEnabled)
            Button("Export More") { model.resetForNewRun() }
                .keyboardShortcut("]", modifiers: [.command, .shift])
                .disabled(model.step != .confirm || model.deleteInProgress)
            Divider()
            Button("Refresh") { model.refreshDevices() }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(model.step != .connect || model.isRefreshing)
            Button("Export") { model.startExport() }
                .keyboardShortcut("e", modifiers: .command)
                .disabled(model.step != .progress || !model.readyToExport)
        }
    }
}
