import SwiftUI

/// Step 1 (Q23): the three connection states as body text — connected
/// (green card dot), locked (yellow dot), no phone (grey) — with the Refresh
/// re-scan button. The device card and its dot live in the shell's left
/// panel.
struct ConnectView: View {
    @ObservedObject var model: WizardModel

    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            Text(stateText)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(model.isRefreshing ? "Refreshing…" : "Refresh") { model.refreshDevices() }
                .disabled(model.isRefreshing)
        }
    }

    /// One text per state (the brief; the mockup's locked frame repeats the
    /// no-phone text — the review decision wins).
    private var stateText: String {
        switch (model.deviceConnected, model.deviceLocked) {
        case (true, false):
            model.isScanning || model.isRefreshing
                ? "iPhone connected. Scanning the photos on the iPhone…"
                : "iPhone connected. Keep it unlocked during the copy."
        case (true, true): "Unlock your iPhone. If the phone asks, tap Trust."
        default: "Make sure your iPhone and Mac are connected with a USB cable."
        }
    }
}
