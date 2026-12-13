import SwiftUI

/// The 5-step wizard chrome (Q25–Q27): header "Step N/5 - <title>" + 5 pips
/// in the content column, a full-height left panel with the four blocks
/// (Connected devices, Overview, Selected, Status) and the Back/Continue
/// footer. The screens keep their current layouts until M3–M6 replace them.
struct WizardShell: View {
    @StateObject private var model = WizardModel()

    /// Fold state of the three panel folds (Q25): Overview and Selected open
    /// at every step change, Status open on Step 1 / closed on Steps 2–5; a
    /// user toggle holds until the next step change reapplies the defaults.
    @State private var overviewOpen = true
    @State private var selectedOpen = true
    @State private var statusOpen = true

    /// The five checklist texts, verbatim from the review (Q26: one text per
    /// item on every screen — item 4 is "Export selected files").
    private let statusTexts = [
        "1. Connect iPhone via USB cable.",
        "2. Select photos to copy",
        "3. Select destination folder",
        "4. Export selected files",
        "5. Confirm deleting photos from iPhone",
    ]

    var body: some View {
        HStack(spacing: 14) {
            panel
                .frame(width: 320)
            content
        }
        .padding(16)
        .onChange(of: model.step) { _ in
            overviewOpen = true
            selectedOpen = true
            statusOpen = model.step == .connect
        }
    }

    // MARK: - Left panel (Q27 blocks)

    /// Connected devices is never a fold; Overview/Selected/Status fold.
    private var panel: some View {
        VStack(alignment: .leading, spacing: 26) {
            deviceBlock
            foldBlock("Overview", open: $overviewOpen, rows: { overviewRows })
            foldBlock("Selected", open: $selectedOpen, rows: { selectedRows })
            foldBlock("Status", open: $statusOpen, rows: { statusRows })
            Spacer()
        }
        .padding(14)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.separator))
    }

    /// Block 1: status dot + device name, or grey dot + "No phone found".
    private var deviceBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Connected devices")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                Circle()
                    .fill(model.deviceConnected ? Color.green : Color.clear)
                    .overlay(Circle().stroke(.secondary, lineWidth: 1))
                    .frame(width: 10, height: 10)
                    .accessibilityHidden(true)
                Text(model.deviceConnected ? model.deviceName : "No phone found")
                Spacer(minLength: 0)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 6).fill(.quinary))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(.separator))
        }
    }

    private func foldBlock(
        _ title: String,
        open: Binding<Bool>,
        @ViewBuilder rows: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                open.wrappedValue.toggle()
            } label: {
                HStack {
                    Text(title)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 8)
                    Image(systemName: open.wrappedValue ? "chevron.down" : "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(open.wrappedValue ? "Hide" : "Show") \(title)")
            if open.wrappedValue {
                rows()
                    .padding(.leading, 14)
            }
        }
    }

    /// Label left, value right.
    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value)
        }
        .font(.callout)
    }

    /// Block 2 (the whole device): the demo's fiction constants; in real
    /// mode only what the browser derives — the item counts once the catalog
    /// is enumerated and the ETA from the app's own rate formula. Sizes,
    /// date ranges and anything else the app cannot know show "…"
    /// (never invented).
    private var overviewRows: some View {
        VStack(alignment: .leading, spacing: 6) {
            if model.usesRealDevice {
                let countsKnown = model.deviceItemCount > 0
                row("photos", countsKnown ? model.devicePhotoCount.formatted() : "…")
                row("videos", countsKnown ? model.deviceVideoCount.formatted() : "…")
                row("total size", "…")
                row("date range", "…")
                row("estimated export time",
                    countsKnown ? "\(WizardModel.exportMinutes(for: model.devicePhotoCount)) mins" : "…")
            } else {
                row("photos", WizardModel.devicePhotos.formatted())
                row("videos", WizardModel.deviceVideos.formatted())
                row("total size", "\(WizardModel.deviceSizeGB) GB")
                row("date range",
                    "\(String(WizardModel.deviceYearRange.lowerBound))–\(String(WizardModel.deviceYearRange.upperBound))")
                row("estimated export time", "\(WizardModel.deviceExportMinutes) mins")
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Block 3 (the current selection): live values only. The photo/video
    /// split and the selection's size are not derivable (scopeTotal is
    /// kinds-agnostic), so those rows stay "…". The date range comes from
    /// the selected years; the last-10 box has no known window.
    private var selectedRows: some View {
        VStack(alignment: .leading, spacing: 6) {
            row("photos", "…")
            row("videos", "…")
            row("total size", "…")
            row("date range", selectedRangeText)
            row("estimated export time",
                model.scopeTotal > 0 ? "\(model.estimatedMinutes) mins" : "…")
            row("destination folder",
                model.destination.map { WizardModel.homeRelativePath($0) } ?? "…")
        }
        .accessibilityElement(children: .combine)
    }

    private var selectedRangeText: String {
        guard let minYear = model.selectedYears.min(),
              let maxYear = model.selectedYears.max()
        else { return "…" }
        return "\(String(minYear))–\(String(maxYear))"
    }

    /// Block 4: the five-item checklist; the ticks come from checklistDone.
    private var statusRows: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(zip(statusTexts, model.checklistDone)), id: \.0) { text, done in
                HStack(alignment: .top, spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(.secondary, lineWidth: 1)
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .bold))
                            .opacity(done ? 1 : 0)
                    }
                    .frame(width: 14, height: 14)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                    Text(text)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    // MARK: - Content column

    private var content: some View {
        VStack(spacing: 0) {
            header
            Divider()
            screen
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.top, 12)
            Divider()
            footer
        }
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
            if model.step == .photos {
                Spacer()
                Button("Clear selection") { model.clearSelection() }
            }
            Spacer()
            if showsPrimary {
                Button(primaryLabel) { primaryAction() }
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

    /// Step 5's only live control (Q20): "Start again" resets and returns to
    /// Step 1. Step 4 keeps the temporary footer "Export" until M5 moves it
    /// into the body.
    private var primaryLabel: String {
        switch model.step {
        case .confirm: "Start again"
        case .progress where !model.copyDone: "Export"
        default: "Continue"
        }
    }

    private func primaryAction() {
        switch model.step {
        case .confirm: model.resetForNewRun()
        case .progress where model.readyToExport:
            model.startExport() // temp wiring until M5's in-body Export button
        default:
            model.next()
        }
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
        // Step 4 hides the footer primary while the copy runs (Q21: only
        // live controls); its Export/Continue here are temporary until M5.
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
}

/// The unfolded per-device details: fictional demo stats, except in real
/// mode where only derivable real counts are shown — stats
/// that cannot be derived for free (GB size, year range, ETA) are hidden,
/// not fabricated.
/// (M1 remnant: still used by WelcomeView until M3 deletes both.)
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
