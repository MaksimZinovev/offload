import SwiftUI
import AppKit

/// Step 5 (Q20/Q31/Q32/Q33): one live control set per state — idle with
/// the Delete button (or one reason line when the gate is off), the
/// confirmation dialog, the running bar (no Cancel), the finished result
/// with grouped reasons, the failure line with Delete again. The shell
/// footer owns "Back" / "Quit" / "Export more".
struct ConfirmView: View {
    @ObservedObject var model: WizardModel
    @State private var confirmDelete = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Delete exported files from iPhone?")
            HStack(alignment: .top, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    deleteControl
                    deletedLine
                }
                Spacer(minLength: 0)
                Text(destinationText)
                    .foregroundStyle(.secondary)
            }
            Button("Reveal in Finder") {
                if let destination = model.exportTargetURL {
                    NSWorkspace.shared.open(destination)
                }
            }
        }
        .confirmationDialog(
            dialogTitle,
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) { model.startDeletion() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The copies stay in the folder on this Mac. You can find the deleted photos in Recently Deleted on the iPhone for 30 days.")
        }
    }

    /// Idle: the Delete button (only when the gate is on) or one reason
    /// line (no copied photos → phone not connected → phone locked);
    /// after a finished deletion the button never returns.
    @ViewBuilder
    private var deleteControl: some View {
        if case .finished = model.deleteState {
            EmptyView()
        } else if model.canDelete {
            Button("Delete") { confirmDelete = true }
                .buttonStyle(.bordered)
        } else if case .idle = model.deleteState, let reason = deleteDisabledReason {
            Text(reason)
                .foregroundStyle(.secondary)
        }
    }

    /// The deletion result line: the zero baseline before a run, the live
    /// count while running, the final line when finished — plus the grouped
    /// reasons when photos were not deleted, and the error line on failure.
    @ViewBuilder
    private var deletedLine: some View {
        switch model.deleteState {
        case .idle:
            if let error = model.lastDeleteError {
                Text(error)
            }
            Text("Deleted 0 of \(model.copiedFiles.count.formatted())")
            ProgressView(value: 0)
        case .running(let done, let total):
            Text("Deleted \(done.formatted()) of \(total.formatted())")
            ProgressView(value: total > 0 ? Double(done) / Double(total) : 0)
        case .finished(let deleted, let notDeleted):
            Text("Deleted \(deleted.formatted()) of \((deleted + notDeleted).formatted())"
                + (notDeleted > 0 ? " · \(notDeleted.formatted()) not deleted" : ""))
            ProgressView(value: 1)
            if let reasons = groupedReasons {
                Text(reasons)
            }
        }
    }

    /// "2 not found on the phone, 1 the copy is not complete" — the
    /// deletion's not-deleted reasons, grouped and counted in first-seen
    /// order.
    private var groupedReasons: String? {
        let reasons = model.notDeletedReasons
        guard !reasons.isEmpty else { return nil }
        var order: [String] = []
        var counts: [String: Int] = [:]
        for reason in reasons {
            if counts[reason] == nil { order.append(reason) }
            counts[reason, default: 0] += 1
        }
        return order.map { "\(counts[$0]!.formatted()) \($0)" }.joined(separator: ", ")
    }

    /// Why the Delete button is off right now (Q31: device paths only —
    /// in the Mac-library mode the copied list is empty, the first line).
    private var deleteDisabledReason: String? {
        if model.copiedFiles.isEmpty { return "No copied photos to delete." }
        if !model.deviceConnected { return "The phone is not connected." }
        if model.deviceLocked { return "Unlock your iPhone to delete the photos." }
        return nil
    }

    /// The dialog count is the number of the photos of the deletion (Q33)
    /// — "1 photo" when one.
    private var dialogTitle: String {
        let count = model.copiedFiles.count
        let photos = count == 1 ? "1 photo" : "\(count.formatted()) photos"
        return "Delete \(photos) from your iPhone?"
    }

    /// The export destination in the home-relative form (~/Pictures/Offload).
    private var destinationText: String {
        model.exportTargetURL.map(WizardModel.homeRelativePath) ?? "…"
    }
}
