import SwiftUI
import AppKit

/// Step 5 (Q20): the MVP confirm — "Delete" is an inert grey control (a
/// later version's work), the progress line sits at its zero baseline; the
/// shell footer owns "Back" / "Quit" / "Export more".
struct ConfirmView: View {
    @ObservedObject var model: WizardModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Delete exported files from iPhone?")
            HStack(alignment: .top, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Button("Delete") {}
                            .buttonStyle(.bordered)
                            .disabled(true)
                        Text("Available in a later version")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Deleted 0 of \(model.scopeTotal.formatted())")
                        ProgressView(value: 0)
                    }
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
    }

    /// The export destination in the home-relative form (~/Pictures/Offload).
    private var destinationText: String {
        model.exportTargetURL.map(WizardModel.homeRelativePath) ?? "…"
    }
}
