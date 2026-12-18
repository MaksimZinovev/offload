import AppKit
import Foundation

/// Env-gated snapshot mode for the visual baseline (`scripts/snap.sh`):
/// `OFFLOAD_SNAPSHOT_STEP=1...5`, `OFFLOAD_SNAPSHOT_APPEARANCE=light|dark`,
/// `OFFLOAD_SNAPSHOT_DIR=<dir>`. No effect unless all three are set, so a
/// normal launch is unchanged. The app uses the demo state (see
/// WizardModel.init), sets the appearance, and writes `<dir>/ready` with
/// the window number once the wizard window is on screen — the window id
/// for `screencapture -l`.
struct Snapshot {
    let step: Int
    let dark: Bool
    let dir: URL

    static let current: Snapshot? = {
        let env = ProcessInfo.processInfo.environment
        guard let stepText = env["OFFLOAD_SNAPSHOT_STEP"],
              let step = Int(stepText), (1...5).contains(step),
              let appearance = env["OFFLOAD_SNAPSHOT_APPEARANCE"],
              appearance == "light" || appearance == "dark",
              let dirText = env["OFFLOAD_SNAPSHOT_DIR"], !dirText.isEmpty
        else { return nil }
        return Snapshot(
            step: step,
            dark: appearance == "dark",
            dir: URL(fileURLWithPath: dirText, isDirectory: true)
        )
    }()

    /// Apply the appearance and report the window number in `<dir>/ready`.
    static func start() {
        guard let snap = current else { return }
        NSApp.appearance = NSAppearance(named: snap.dark ? .darkAqua : .aqua)
        Task { @MainActor in
            for _ in 0..<200 {
                if let window = NSApp.windows.first(where: {
                    $0.isVisible && $0.windowNumber > 0 && $0.frame.width > 100
                }) {
                    // Key window: active traffic lights and non-dimmed controls.
                    NSApp.activate(ignoringOtherApps: true)
                    window.makeKeyAndOrderFront(nil)
                    if window.isKeyWindow {
                        try? await Task.sleep(for: .milliseconds(400)) // first render
                        if window.isKeyWindow {
                            let ready = snap.dir.appendingPathComponent("ready")
                            try? "\(window.windowNumber)\n".write(to: ready, atomically: true, encoding: .utf8)
                            return
                        }
                    }
                }
                try? await Task.sleep(for: .milliseconds(100))
            }
            FileHandle.standardError.write(Data("snapshot: window never appeared\n".utf8))
        }
    }
}
