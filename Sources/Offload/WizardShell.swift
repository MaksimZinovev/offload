import AppKit
import SwiftUI

/// The 5-step wizard chrome (Q25–Q27): header "Step N/5 - <title>" + 5 pips
/// in the content column, a full-height left panel with the four blocks
/// (Connected devices, Overview, Selected, Status) and the Back/Continue
/// footer. The screens keep their current layouts until M3–M6 replace them.
struct WizardShell: View {
    @ObservedObject var model: WizardModel

    /// Fold state of the three panel folds (Q25): Overview and Selected open
    /// at every step change, Status open on Step 1 / closed on Steps 2–5; a
    /// user toggle holds until the next step change reapplies the defaults.
    @State private var overviewOpen = true
    @State private var selectedOpen = true
    @State private var statusOpen = true

    /// The five checklist texts, verbatim from the review (Q26: one text per
    /// item on every screen — item 4 is "Export selected photos").
    private let statusTexts = [
        "1. Connect iPhone via USB cable.",
        "2. Select photos to copy",
        "3. Select destination folder",
        "4. Export selected photos",
        "5. Delete photos from iPhone",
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
        .onAppear { statusOpen = model.step == .connect }
    }

    // MARK: - Left panel (Q27 blocks)

    /// Connected devices is never a fold; Overview/Selected/Status fold.
    /// The build stamp sits at the panel's bottom, visible on every step.
    private var panel: some View {
        VStack(alignment: .leading, spacing: 14) {
            deviceBlock
            foldBlock("Overview",
                      busy: model.isScanning || model.isRefreshing,
                      open: $overviewOpen, rows: { overviewRows })
            foldBlock("Selected", open: $selectedOpen, rows: { selectedRows })
            foldBlock("Status", open: $statusOpen, rows: { statusRows })
            Spacer()
            Text(buildInfo)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(12)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.separator))
    }

    /// Block 1: the state dot + device name — or grey dot + "No phone
    /// found". The card frame belongs to a connection (mockup 1.3: none
    /// while no phone); the dot is green unlocked, yellow locked (Q23).
    private var deviceBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Connected devices")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                Circle()
                    .fill(deviceDotColor)
                    .overlay(Circle().stroke(.secondary, lineWidth: 1))
                    .frame(width: 10, height: 10)
                    .accessibilityHidden(true)
                Text(model.deviceConnected ? model.deviceName : "No phone found")
                Spacer(minLength: 0)
            }
            .padding(10)
            .background {
                if model.deviceConnected { RoundedRectangle(cornerRadius: 6).fill(.quinary) }
            }
            .overlay {
                if model.deviceConnected { RoundedRectangle(cornerRadius: 6).stroke(.separator) }
            }
        }
    }

    /// Q23: green unlocked, yellow locked; no phone is the empty fill over
    /// the shared grey stroke.
    private var deviceDotColor: Color {
        if !model.deviceConnected { return .clear }
        return model.deviceLocked ? .yellow : .green
    }

    private func foldBlock(
        _ title: String,
        busy: Bool = false,
        open: Binding<Bool>,
        @ViewBuilder rows: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                open.wrappedValue.toggle()
            } label: {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.secondary)
                    if busy {
                        ProgressView()
                            .controlSize(.small)
                            .accessibilityHidden(true)
                        Text("Scanning iPhone…")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: open.wrappedValue ? "chevron.down" : "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(open.wrappedValue ? "Hide" : "Show") \(title)\(busy ? ", scanning iPhone" : "")")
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

    /// Block 2 (the whole device): the demo's fiction constants, or in real
    /// mode only what the browser derives — the item counts once the
    /// catalog is complete and the ETA from the app's own rate formula.
    /// Sizes, date ranges and anything else the app cannot know show "…"
    /// (never invented). The rows stay put while scanning/refreshing (the
    /// indicator lives in the Overview header) so the blocks below do not
    /// jump.
    private var overviewRows: some View {
        VStack(alignment: .leading, spacing: 4) {
            if model.usesRealDevice {
                let countsKnown = model.deviceCatalogReady
                row("photos", countsKnown ? model.devicePhotoCount.formatted() : "…")
                row("videos", countsKnown ? model.deviceVideoCount.formatted() : "…")
                row("total size", "…")
                row("date range", "…")
                row("estimated export time",
                    countsKnown ? WizardModel.minutesText(
                        WizardModel.exportMinutes(for: model.devicePhotoCount)) : "…")
            } else {
                row("photos", WizardModel.devicePhotos.formatted())
                row("videos", WizardModel.deviceVideos.formatted())
                row("total size", "\(WizardModel.deviceSizeGB) GB")
                row("date range",
                    "\(String(WizardModel.deviceYearRange.lowerBound))–\(String(WizardModel.deviceYearRange.upperBound))")
                row("estimated export time", WizardModel.minutesText(WizardModel.deviceExportMinutes))
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Block 3 (the current selection): live values only. The selection
    /// count (scopeTotal, kinds-agnostic) is the "photos" row — "…" when
    /// 0; the video split and the size are not derivable, so they stay
    /// "…". The date range comes from the selected years; the last-10 box
    /// has no known window.
    private var selectedRows: some View {
        VStack(alignment: .leading, spacing: 4) {
            row("photos", model.scopeTotal > 0 ? model.scopeTotal.formatted() : "…")
            row("videos", "…")
            row("total size", "…")
            row("date range", selectedRangeText)
            row("estimated export time",
                model.scopeTotal > 0 ? WizardModel.minutesText(model.estimatedMinutes) : "…")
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
        VStack(alignment: .leading, spacing: 8) {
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
        case .connect: "Connect iPhone"
        case .photos: "Select photos"
        case .destination: "Select destination"
        case .progress: "Export photos"
        case .confirm: "Delete photos"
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
        // Q27 mapping: M3 replaced the 3 old Step-1 views with ConnectView;
        // M4–M6 replace the remaining screens.
        switch model.step {
        case .connect: ConnectView(model: model)
        case .photos: ScopeView(model: model)
        case .destination: DestinationView(model: model)
        case .progress: ExportProgressView(model: model)
        case .confirm: ConfirmView(model: model)
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            if model.canGoBack {
                Button("Back") { model.back() }
            }
            if model.step == .photos {
                Spacer(minLength: 0)
                Button("Clear selection") { model.clearSelection() }
            }
            Spacer(minLength: 0)
            if let reason = nextDisabledReason {
                Text(reason)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if model.step == .confirm {
                // Step 5 only (M6): "Quit" closes the app; "Export more" is
                // the primary on its right.
                Button("Quit") { NSApp.terminate(nil) }
            }
            if showsPrimary {
                Button(primaryLabel) { primaryAction() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!model.primaryEnabled)
            }
        }
        // Q32: Step 5's footer (Back/Quit/Export more) is inert while the
        // deletion runs — a mid-run reset would leave wrong state.
        .disabled(model.deleteInProgress)
        .padding(.top, 8)
    }

    /// Step 5's primary (Q20/M6): "Export more" — the old "Start again",
    /// same action (resetForNewRun) — resets and returns to Step 1; the new
    /// "Quit" sits on its left. Step 4's primary is Continue (the in-body
    /// Export button owns starting the copy).
    private var primaryLabel: String {
        switch model.step {
        case .confirm: "Export more"
        default: "Continue"
        }
    }

    private func primaryAction() {
        switch model.step {
        case .confirm: model.resetForNewRun()
        default:
            model.next()
        }
    }

    /// Always-visible build identity ("Offload 0.2.0 · a1b2c3d"); "dev" in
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
        // Step 4's Continue hides while the copy runs (Q21: the state shows
        // only its live controls; Cancel is the in-body one).
        case .progress: !model.runInProgress
        default: true
        }
    }

    /// Why the primary button is off, shown next to it. Step 1's body text
    /// already gives the reason; Step 4's running state hides the button.
    private var nextDisabledReason: String? {
        guard showsPrimary, !model.primaryEnabled else { return nil }
        switch model.step {
        case .photos:
            return model.isScanning
                ? "Waiting for the iPhone to finish scanning."
                : "Select at least one photo to continue."
        case .progress:
            return "Copy the photos to continue."
        default:
            return nil
        }
    }
}
