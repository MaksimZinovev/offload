import AppKit
import SwiftUI

/// The 5-step wizard chrome (Q25–Q27): header "Step N/5 - <title>" + 5 pips
/// in the content column, a full-height left panel with the four blocks
/// (Connected devices, Overview, Selected, Status) and the Back/Continue
/// footer. Restyled with the Offload design kit (design/KIT.md): inset
/// sidebar panel, quiet cards and rows, 26 pt step title; the step screens
/// keep their current layouts in this pilot.
struct WizardShell: View {
    @ObservedObject var model: WizardModel

    /// Fold state of the three panel folds (Q25): Overview and Selected open
    /// at every step change, Status open on Step 1 / closed on Steps 2–5; a
    /// user toggle holds until the next step change reapplies the defaults.
    @State private var overviewOpen = true
    @State private var selectedOpen = true
    @State private var statusOpen = true

    /// Which footer button holds keyboard focus (design/KIT.md focus ring).
    @FocusState private var focusedFooterButton: FooterButton?

    private enum FooterButton: Hashable {
        case back
        case clearSelection
        case quit
        case primary
    }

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
        HStack(spacing: 0) {
            panel
                .frame(width: Metric.sidebarWidth)
                .padding(.leading, Metric.sidebarInset)
                .padding(.vertical, Metric.sidebarInset)
            content
        }
        .background(Ink.window)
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
        KitSidebarPanel {
            VStack(alignment: .leading, spacing: Metric.sidebarBlockGap) {
                deviceBlock
                VStack(alignment: .leading, spacing: Metric.foldGap) {
                    foldBlock("Overview",
                              busy: model.isScanning || model.isRefreshing,
                              open: $overviewOpen, rows: { overviewRows })
                    foldBlock("Selected", open: $selectedOpen, rows: { selectedRows })
                    foldBlock("Status", open: $statusOpen, rows: { statusRows })
                }
                Spacer(minLength: 0)
                KitBuildStamp(text: buildInfo)
                    .padding(.horizontal, Metric.rowInset)
            }
        }
    }

    /// Block 1: the state dot + device name — or grey dot + "No phone
    /// found". The card frame belongs to a connection (mockup 1.3: none
    /// while no phone); the dot is green unlocked, yellow locked (Q23).
    private var deviceBlock: some View {
        KitDeviceCard(
            state: deviceState,
            name: model.deviceConnected ? model.deviceName : "No phone found"
        )
    }

    /// Q23: green unlocked, yellow locked; no phone is the empty fill over
    /// the shared grey stroke.
    private var deviceState: KitDeviceState {
        if !model.deviceConnected { return .none }
        return model.deviceLocked ? .locked : .unlocked
    }

    private func foldBlock(
        _ title: String,
        busy: Bool = false,
        open: Binding<Bool>,
        @ViewBuilder rows: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: Metric.foldHeaderGap) {
            KitFoldHeader(title: title, busy: busy, open: open.wrappedValue) {
                withAnimation(Motion.fold) { open.wrappedValue.toggle() }
            }
            if open.wrappedValue {
                rows()
                    .padding(.horizontal, Metric.rowInset)
                    .transition(.opacity)
            }
        }
    }

    /// Block 2 (the whole device): the demo's fiction constants, or in real
    /// mode only what the browser derives — the item counts once the
    /// catalog is complete and the ETA from the app's own rate formula.
    /// Sizes, date ranges and anything else the app cannot know show "…"
    /// (never invented). The rows stay put while scanning/refreshing (the
    /// indicator lives in the Overview header) so the blocks below do not
    /// jump.
    private var overviewRows: some View {
        VStack(alignment: .leading, spacing: Metric.rowGap) {
            if model.usesRealDevice {
                let countsKnown = model.deviceCatalogReady
                KitValueRow(label: "photos",
                            value: countsKnown ? model.devicePhotoCount.formatted() : "…")
                KitValueRow(label: "videos",
                            value: countsKnown ? model.deviceVideoCount.formatted() : "…")
                KitValueRow(label: "total size",
                            value: countsKnown && model.deviceTotalBytes > 0
                                ? WizardModel.sizeText(model.deviceTotalBytes)
                                : "…")
                KitValueRow(label: "date range",
                            value: countsKnown
                                ? model.deviceYearRange.map(WizardModel.yearRangeText) ?? "…"
                                : "…")
                KitValueRow(label: "estimated export time",
                            value: countsKnown ? WizardModel.minutesText(
                                WizardModel.exportMinutes(for: model.devicePhotoCount)) : "…")
            } else {
                KitValueRow(label: "photos", value: WizardModel.devicePhotos.formatted())
                KitValueRow(label: "videos", value: WizardModel.deviceVideos.formatted())
                KitValueRow(label: "total size", value: "\(WizardModel.deviceSizeGB) GB")
                KitValueRow(label: "date range",
                            value: "\(String(WizardModel.deviceYearRange.lowerBound))–\(String(WizardModel.deviceYearRange.upperBound))")
                KitValueRow(label: "estimated export time",
                            value: WizardModel.minutesText(WizardModel.deviceExportMinutes))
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
        let realStats = model.usesRealDevice ? model.selectionStats : nil
        let hasSelection = model.scopeTotal > 0
        return VStack(alignment: .leading, spacing: Metric.rowGap) {
            KitValueRow(label: "photos",
                        value: hasSelection ? model.scopeTotal.formatted() : "…")
            KitValueRow(label: "videos",
                        value: model.usesRealDevice
                            ? (hasSelection ? realStats.map { $0.videoCount.formatted() } ?? "…" : "…")
                            : "…")
            KitValueRow(label: "total size",
                        value: model.usesRealDevice
                            ? (hasSelection && (realStats?.totalBytes ?? 0) > 0
                                ? WizardModel.sizeText(realStats?.totalBytes ?? 0)
                                : "…")
                            : "…")
            KitValueRow(label: "date range",
                        value: model.usesRealDevice
                            ? (hasSelection ? realStats?.yearRange.map(WizardModel.yearRangeText) ?? "…" : "…")
                            : selectedRangeText)
            KitValueRow(label: "estimated export time",
                        value: hasSelection ? WizardModel.minutesText(model.estimatedMinutes) : "…")
            KitValueRow(label: "destination folder",
                        value: model.destination.map { WizardModel.homeRelativePath($0) } ?? "…")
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
        VStack(alignment: .leading, spacing: Metric.checklistGap) {
            ForEach(Array(zip(statusTexts, model.checklistDone)), id: \.0) { text, done in
                KitChecklistRow(text: text, done: done)
            }
        }
    }

    // MARK: - Content column

    private var content: some View {
        VStack(spacing: 0) {
            KitStepHeader(
                title: "Step \(model.step.rawValue)/5 - \(stepTitle)",
                step: model.step.rawValue,
                total: 5
            )
            KitHairline()
            screen
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.top, 12)
                .padding(.horizontal, Metric.contentPageMargin)
            KitHairline()
            footer
        }
        .background(Ink.content)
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
                    .buttonStyle(KitSecondaryButtonStyle(focused: focusedFooterButton == .back))
                    .focused($focusedFooterButton, equals: .back)
            }
            if model.step == .photos {
                Spacer(minLength: 0)
                Button("Clear selection") { model.clearSelection() }
                    .buttonStyle(KitSecondaryButtonStyle(focused: focusedFooterButton == .clearSelection))
                    .focused($focusedFooterButton, equals: .clearSelection)
            }
            Spacer(minLength: 0)
            if let reason = nextDisabledReason {
                Text(reason)
                    .kitType(KitType.meta)
                    .foregroundStyle(Ink.secondary)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if model.step == .confirm {
                // Step 5 only (M6): "Quit" closes the app; "Export more" is
                // the primary on its right.
                Button("Quit") { NSApp.terminate(nil) }
                    .buttonStyle(KitSecondaryButtonStyle(focused: focusedFooterButton == .quit))
                    .focused($focusedFooterButton, equals: .quit)
            }
            if showsPrimary {
                Button(primaryLabel) { primaryAction() }
                    .buttonStyle(KitPrimaryButtonStyle(focused: focusedFooterButton == .primary))
                    .focused($focusedFooterButton, equals: .primary)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!model.primaryEnabled)
            }
        }
        // Q32: Step 5's footer (Back/Quit/Export more) is inert while the
        // deletion runs — a mid-run reset would leave wrong state.
        .disabled(model.deleteInProgress)
        .padding(.horizontal, Metric.contentPageMargin)
        .padding(.vertical, 12)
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

    /// Always-visible build identity ("Offload 0.3.0 · a1b2c3d"); "dev" in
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
