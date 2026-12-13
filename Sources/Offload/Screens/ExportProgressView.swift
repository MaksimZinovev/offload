import SwiftUI
import AppKit
import PhotosExportCore

/// Step 4 (Q21): "Export" starts the copy; one live control set per state —
/// ready (+ the stop reason when the last run died), copying (bar + Cancel),
/// complete (result line + Reveal in Finder). No grey buttons.
struct ExportProgressView: View {
    @ObservedObject var model: WizardModel
    @State private var showCancelConfirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Export selected files")
            switch model.run {
            case .idle:
                readyState
            case .running(let done, let total):
                runningState(done: done, total: total)
            case .finished(let summary):
                finishedState(summary)
            }
        }
    }

    /// Ready: the Export button; the copy starts only on this press.
    private var readyState: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button("Export") { model.startExport() }
            if let message = model.lastRunError {
                Text(message)
            }
        }
    }

    /// Copying: count + hourglass, bar, remaining-time line, Cancel
    /// (confirm first; cancel returns to Ready).
    private func runningState(done: Int, total: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "hourglass")
                Text("Copied \(done.formatted()) of \(total.formatted())")
            }
            .accessibilityElement(children: .combine)
            ProgressView(value: total > 0 ? Double(done) / Double(total) : 0)
            Text(remainingLabel(done: done, total: total))
            Button("Cancel", role: .destructive) { showCancelConfirm = true }
        }
        .confirmationDialog(
            "Cancel the copy?",
            isPresented: $showCancelConfirm,
            titleVisibility: .visible
        ) {
            Button("Stop copying and go back", role: .destructive) {
                model.cancelExport()
            }
        }
    }

    /// Complete: the finished count, the full bar, the result line, Reveal.
    private func finishedState(_ summary: ExportSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Copied \(summary.total.formatted()) of \(summary.total.formatted())")
            ProgressView(value: 1)
            Text(resultLine(summary))
            Button("Reveal in Finder") {
                if let destination = model.exportTargetURL {
                    NSWorkspace.shared.open(destination)
                }
            }
        }
    }

    /// Remaining time: the frozen ETA scaled by the part still to copy
    /// (minimum 1 minute).
    private func remainingLabel(done: Int, total: Int) -> String {
        let minutes = total > 0
            ? max(1, Int((Double(model.etaMinutes) * Double(total - done) / Double(total)).rounded(.up)))
            : 1
        return minutes == 1 ? "about 1 minute left" : "about \(minutes) minutes left"
    }

    /// "Copied to <destination> · 0 problems" — or "· N files not copied"
    /// when the summary carries failures.
    private func resultLine(_ summary: ExportSummary) -> String {
        let destination = model.exportTargetURL.map(WizardModel.displayPath) ?? "?"
        return summary.failed == 0
            ? "Copied to \(destination) · 0 problems"
            : "Copied to \(destination) · \(summary.failed.formatted()) files not copied"
    }
}
