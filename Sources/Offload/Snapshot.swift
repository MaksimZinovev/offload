import AppKit
import Foundation

/// Env-gated snapshot mode for the visual baseline (`scripts/snap.sh`):
/// `OFFLOAD_SNAPSHOT_STEP=1...5`, `OFFLOAD_SNAPSHOT_APPEARANCE=light|dark`,
/// `OFFLOAD_SNAPSHOT_DIR=<dir>`, and the optional
/// `OFFLOAD_SNAPSHOT_SCENARIO=scanning|empty|refreshing` (states the demo
/// cannot reach on its own) and `OFFLOAD_SNAPSHOT_SIZE=WxH` (content size
/// override, for the resized-window captures). With no snapshot var set a
/// normal launch is unchanged and nothing is printed; once any of them is
/// set, all of them are validated and a bad value exits 1 with a
/// `snapshot: <reason>` line on stderr. The app uses the demo state (see
/// WizardModel.init), sets the appearance, and writes `<dir>/ready` with the
/// window number once the wizard window is on screen — the window id for
/// `screencapture -l`.
struct Snapshot {
    let step: Int
    let dark: Bool
    let dir: URL
    let scenario: String?
    let size: CGSize?

    static let current: Snapshot? = {
        let env = ProcessInfo.processInfo.environment
        let scenarioText = env["OFFLOAD_SNAPSHOT_SCENARIO"] ?? ""
        let sizeText = env["OFFLOAD_SNAPSHOT_SIZE"] ?? ""
        let requested = env["OFFLOAD_SNAPSHOT_STEP"] != nil
            || env["OFFLOAD_SNAPSHOT_APPEARANCE"] != nil
            || env["OFFLOAD_SNAPSHOT_DIR"] != nil
            || !scenarioText.isEmpty
            || !sizeText.isEmpty
        guard requested else { return nil }

        guard let stepText = env["OFFLOAD_SNAPSHOT_STEP"],
              let step = Int(stepText), (1...5).contains(step) else {
            fail("OFFLOAD_SNAPSHOT_STEP must be 1...5 (got: \"\(env["OFFLOAD_SNAPSHOT_STEP"] ?? "unset")\")")
        }
        guard let appearance = env["OFFLOAD_SNAPSHOT_APPEARANCE"],
              appearance == "light" || appearance == "dark" else {
            fail("OFFLOAD_SNAPSHOT_APPEARANCE must be light or dark (got: \"\(env["OFFLOAD_SNAPSHOT_APPEARANCE"] ?? "unset")\")")
        }
        guard let dirText = env["OFFLOAD_SNAPSHOT_DIR"], !dirText.isEmpty else {
            fail("OFFLOAD_SNAPSHOT_DIR must be a non-empty path")
        }
        var scenario: String?
        if !scenarioText.isEmpty {
            guard ["scanning", "empty", "refreshing"].contains(scenarioText) else {
                fail("OFFLOAD_SNAPSHOT_SCENARIO must be scanning, empty, or refreshing (got: \"\(scenarioText)\")")
            }
            scenario = scenarioText
        }
        var size: CGSize?
        if !sizeText.isEmpty {
            guard let parsed = parseSize(sizeText) else {
                fail("OFFLOAD_SNAPSHOT_SIZE must be WxH with W >= 760 and H >= 560 (got: \"\(sizeText)\")")
            }
            size = parsed
        }
        return Snapshot(
            step: step,
            dark: appearance == "dark",
            dir: URL(fileURLWithPath: dirText, isDirectory: true),
            scenario: scenario,
            size: size
        )
    }()

    /// "WxH" → content size; nil for anything else or below the window minimum.
    private static func parseSize(_ text: String) -> CGSize? {
        let parts = text.lowercased().split(separator: "x", omittingEmptySubsequences: false)
        guard parts.count == 2, let w = Int(parts[0]), let h = Int(parts[1]),
              w >= 760, h >= 560 else { return nil }
        return CGSize(width: w, height: h)
    }

    /// Print `snapshot: <reason>` on stderr and exit 1 (bad snapshot env or
    /// a failed ready-file write: fail loudly, never a silent fallback).
    private static func fail(_ reason: String) -> Never {
        FileHandle.standardError.write(Data("snapshot: \(reason)\n".utf8))
        exit(1)
    }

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
                    // Fixed capture size (760x560 unless overridden): a stale
                    // saved frame must not change the baseline. SwiftUI still
                    // writes the frame to this app's defaults, so snap.sh
                    // clears the saved-frame keys when it finishes.
                    window.setContentSize(snap.size ?? CGSize(width: 760, height: 560))
                    window.makeKeyAndOrderFront(nil)
                    if window.isKeyWindow {
                        try? await Task.sleep(for: .milliseconds(400)) // first render
                        if window.isKeyWindow {
                            let ready = snap.dir.appendingPathComponent("ready")
                            do {
                                try "\(window.windowNumber)\n".write(to: ready, atomically: true, encoding: .utf8)
                            } catch {
                                fail("could not write \(ready.path): \(error.localizedDescription)")
                            }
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
