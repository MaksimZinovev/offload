import SwiftUI

/// The 5-step wizard chrome: header "Step N/5 - <title>" + 5 pips,
/// connected-devices line (steps 2+), center screen, footer controls.
/// (M1: the screens keep their current layouts; the Q27 chrome rebuild
/// lands at M2.)
struct WizardShell: View {
    @StateObject private var model = WizardModel()
    /// Unfold state of the compact devices line — persists across steps 2-5.
    /// Welcome owns its own (large) device block instead.
    @State private var deviceDetailsUnfolded = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            VStack(alignment: .leading, spacing: 12) {
                if model.step != .connect {
                    ConnectedDevicesLine(model: model, unfolded: $deviceDetailsUnfolded)
                }
                screen
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            footer
        }
        .padding(16)
    }

    private var stepTitle: String {
        switch model.step {
        case .connect: "Connect"
        case .photos: "Select photos"
        case .destination: "Select destination"
        case .progress: "Export"
        case .confirm: "Confirm"
        }
    }

    private var header: some View {
        HStack {
            Text("Step \(model.step.rawValue)/5 - \(stepTitle)")
            Spacer()
            pips
        }
        .padding(.bottom, 8)
    }

    /// Five square pips — filled through the current step (mockup).
    private var pips: some View {
        HStack(spacing: 6) {
            ForEach(1...5, id: \.self) { pip in
                RoundedRectangle(cornerRadius: 2)
                    .fill(pip <= model.step.rawValue ? Color.accentColor : Color.clear)
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(.secondary, lineWidth: 1))
                    .frame(width: 12, height: 12)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(model.step.rawValue) of 5")
    }

    @ViewBuilder
    private var screen: some View {
        // Q27 mapping: the 5 steps route to the existing screens; Step 1
        // merges into one view at M3 (ConnectDeviceView holds it for now).
        switch model.step {
        case .connect: ConnectDeviceView(model: model)
        case .photos: ScopeView(model: model)
        case .destination: DestinationView(model: model)
        case .progress: ExportProgressView(model: model)
        case .confirm: SummaryView(model: model)
        }
    }

    private var footer: some View {
        HStack {
            if model.canGoBack {
                Button("Back") { model.back() }
            }
            Spacer()
            if model.step == .photos {
                Button("Clear selection") { model.clearSelection() }
            }
            Spacer()
            if showsPrimary {
                Button(model.step == .progress && !model.copyDone ? "Export" : "Continue") { primaryAction() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!nextEnabled)
            }
        }.overlay(alignment: .leading) {
            Text(buildInfo)
                .font(.system(size: 9).monospaced())
                .foregroundStyle(.tertiary)
                .offset(y: 14) // hangs below the bar: never collides with Back/Continue
        }
        .padding(.top, 8)
    }

    /// Always-visible build identity ("Offload 0.1.1 · a1b2c3d"); "dev" in
    /// unbundled swift-run launches (make-app.sh stamps the real values into
    /// the bundle's Info.plist after assembly). Answers "which build is this?".
    private var buildInfo: String {
        let bundle = Bundle.main
        guard bundle.bundleIdentifier != nil,
              let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        else { return "Offload · dev" }
        let commit = (bundle.object(forInfoDictionaryKey: "OffloadCommitHash") as? String)
            .map { " · \($0)" } ?? ""
        return "Offload \(version)\(commit)"
    }

    private var showsPrimary: Bool {
        switch model.step {
        case .confirm: false // Step 5: the footer "Start again" lands at M6
        // Step 4 hides the footer primary while the copy runs (Q-B: only
        // live controls); its Export/Continue are the temp wiring below.
        case .progress: !model.runInProgress
        default: true
        }
    }

    private var nextEnabled: Bool {
        switch model.step {
        case .connect: model.deviceConnected && !model.deviceLocked
        case .photos: model.scopeTotal > 0
        case .progress: model.readyToExport || model.copyDone
        default: true
        }
    }

    private func primaryAction() {
        switch model.step {
        case .progress where model.readyToExport:
            model.startExport() // temp wiring until M5's in-body Export button
        default:
            model.next()
        }
    }
}

/// Compact "Connected devices:" chrome line (steps 2+): status dot,
/// device name (or "none"), unfold chevron into the detail rows.
struct ConnectedDevicesLine: View {
    @ObservedObject var model: WizardModel
    @Binding var unfolded: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(model.deviceConnected ? Color.green : Color.clear)
                    .overlay(Circle().stroke(.secondary, lineWidth: 1))
                    .frame(width: 8, height: 8)
                    .accessibilityHidden(true)
                Text("Connected devices:")
                    .foregroundStyle(.secondary)
                Text(model.deviceConnected ? model.deviceName : "none")
                    .foregroundStyle(.secondary)
                if model.deviceConnected {
                    Button {
                        unfolded.toggle()
                    } label: {
                        Image(systemName: unfolded ? "chevron.down" : "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(unfolded ? "Hide device details" : "Show device details")
                }
            }
            .font(.callout)
            if model.deviceConnected, unfolded {
                DeviceDetailsRows(model: model)
                    .padding(.leading, 14)
            }
        }
    }
}

/// The unfolded per-device details: fictional demo stats, except in real
/// mode where only derivable real counts are shown — stats
/// that cannot be derived for free (GB size, year range, ETA) are hidden,
/// not fabricated.
struct DeviceDetailsRows: View {
    @ObservedObject var model: WizardModel

    // String(year) — LocalizedStringKey would locale-format plain Ints ("2,018–2,026").
    private var yearRangeText: String {
        "\(String(WizardModel.deviceYearRange.lowerBound))–\(String(WizardModel.deviceYearRange.upperBound))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if model.usesRealDevice {
                // Item count 0 also covers "connected, still enumerating" —
                // nothing is invented meanwhile.
                if model.deviceItemCount > 0 {
                    Text("\(model.devicePhotoCount.formatted()) photos")
                    Text("\(model.deviceVideoCount.formatted()) videos")
                }
            } else {
                Text("\(WizardModel.devicePhotos.formatted()) photos")
                Text("\(WizardModel.deviceVideos.formatted()) videos")
                Text("\(WizardModel.deviceSizeGB) GB total size")
                Text("\(yearRangeText) date range")
                Text("≈ \(WizardModel.deviceExportMinutes) mins estimated export time")
            }
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
    }
}