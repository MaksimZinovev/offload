import SwiftUI
import AppKit
#if !OFFLOAD_APP_STORE
import PhotosExportCore
#endif

/// Step 4 (Q21): "Export" starts the copy; one live control set per state —
/// ready (+ the stop reason when the last run died), copying (bar + Cancel),
/// complete (result line + Reveal in Finder). No grey buttons.
/// Pacing note: the mock's tick count scales with the selection — the
/// "last 10 photos" default runs ~3.5 s; bigger selections cap at ~41 s.
struct ExportProgressView: View {
    @ObservedObject var model: WizardModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            switch model.run {
            case .idle:
                readyState
            case .running(let done, let total):
                runningState(done: done, total: total)
            case .finished(let summary):
                finishedState(summary)
            }
        }
        .alert(cancelDialogTitle, isPresented: cancelDialogShown) {
            Button("OK") { model.acknowledgeCancel() }
        }
    }

    /// Step 4's cancel-result dialog (M5.1): "The copy stopped. N of M
    /// photos copied." — N the count at cancel time ("1 photo" when one);
    /// OK returns to the clean ready state.
    private var cancelDialogShown: Binding<Bool> {
        Binding(
            get: { model.cancelResult != nil && !model.runInProgress },
            set: { if !$0 { model.acknowledgeCancel() } }
        )
    }

    private var cancelDialogTitle: String {
        guard let result = model.cancelResult else { return "" }
        let photos = result.done == 1 ? "1 photo" : "\(result.done.formatted()) photos"
        return "The copy stopped. \(photos) of \(result.total.formatted()) copied."
    }

    /// Ready: one instruction + the Export button; the copy starts only on
    /// this press.
    private var readyState: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Copy the selected photos to the destination folder.")
            Button("Export") { model.startExport() }
            if let message = model.lastRunError {
                Text(message)
            }
        }
    }

    /// Copying: count + hourglass, bar, remaining-time line, Cancel —
    /// the stop is immediate (M5.1), no confirm dialog.
    private func runningState(done: Int, total: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "hourglass")
                Text("Copied \(done.formatted()) of \(total.formatted())")
            }
            .accessibilityElement(children: .combine)
            ProgressView(value: total > 0 ? Double(done) / Double(total) : 0)
            Text(remainingLabel(done: done, total: total))
            Button("Cancel", role: .destructive) { model.cancelExport() }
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

    /// "Copied to <destination> · 0 problems" — or "· N photos not copied"
    /// when the summary carries failures.
    private func resultLine(_ summary: ExportSummary) -> String {
        let destination = model.exportTargetURL.map(WizardModel.displayPath) ?? "?"
        guard summary.failed > 0 else {
            return "Copied to \(destination) · 0 problems"
        }
        let notCopied = summary.failed == 1
            ? "1 photo not copied"
            : "\(summary.failed.formatted()) photos not copied"
        return "Copied to \(destination) · \(notCopied)"
    }
}
