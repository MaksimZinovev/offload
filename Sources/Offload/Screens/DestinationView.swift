import SwiftUI
import AppKit

/// Step 3 (Q24): the one real system picker. The default (~/Pictures/Offload)
/// counts as chosen; "Browse" sets the exact picked folder — the app makes
/// no extra folder.
struct DestinationView: View {
    @ObservedObject var model: WizardModel

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Choose where the photos are copied.")
            HStack(alignment: .top, spacing: 24) {
                Button("Browse") { chooseFolder() }
                Spacer()
                if let destination = model.destination {
                    Text("Selected: \(WizardModel.displayPath(destination))")
                }
            }
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Choose where Offload will copy your photos"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        model.setDestination(url)
    }
}
