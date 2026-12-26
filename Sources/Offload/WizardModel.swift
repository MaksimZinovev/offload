import Combine
import Foundation
import OffloadKit
#if !OFFLOAD_APP_STORE
import PhotosExportCore
#endif

/// The wizard's state machine. Single-threaded on the main actor; all state
/// is enum/Bool/URL values — no optional piles.
///
/// The iPhone browser supplies the catalog and runs copies and deletions.
/// The GitHub edition also supports the Mac library and demo modes.
@MainActor
final class WizardModel: ObservableObject {
    enum Step: Int {
        case connect = 1, photos, destination, progress, confirm
    }

    enum RunState {
        case idle
        case running(done: Int, total: Int)
        case finished(ExportSummary)
    }

    @Published private(set) var step: Step = .connect
    /// Highest step reached this run (the Status-checklist ticks, Q-E);
    /// reset by resetForNewRun().
    @Published private(set) var highestStep: Step = .connect
    @Published var deviceConnected = false
    /// Mirrors DeviceSnapshot.locked (real mode only; demo never locks).
    @Published private(set) var deviceLocked = false
    /// Real-mode mirrors of DeviceSource's snapshot; mock mode never touches
    /// these (the name stays the fiction default, counts stay 0).
    @Published private(set) var deviceName = WizardModel.fictionDeviceName
    @Published private(set) var devicePhotoCount = 0
    @Published private(set) var deviceVideoCount = 0
    /// Real-mode overview stats from the loaded catalog; 0/nil when unknown.
    @Published private(set) var deviceTotalBytes: Int64 = 0
    @Published private(set) var deviceYearRange: ClosedRange<Int>?
    /// Mirrors DeviceSnapshot.catalogReady — the complete catalog arrived,
    /// so the counts are final (an empty phone reads 0, not "…").
    @Published private(set) var deviceCatalogReady = false
    /// Real mode, phone connected and unlocked, catalog still loading: the
    /// left panel shows the scanning line instead of counts. A failed
    /// session open that is not the lock error stops the claim; snapshot
    /// mode can force it for captures (see applySnapshotScenario).
    @Published private(set) var isScanning = false
    /// Real-mode mirror of DeviceSnapshot.refreshing — a real Refresh
    /// request is in flight on the device side (session reopen or browser
    /// restart).
    @Published private(set) var deviceRefreshing = false
    /// Step 1 "Refresh" busy flag: on from the click until the 700 ms
    /// minimum beat has passed AND (real mode) the device side is quiet —
    /// see finishRefreshIfReady(). Demo has no device side, so it clears at
    /// the beat.
    @Published private(set) var isRefreshing = false
    private var refreshMinimumElapsed = false
    private var refreshTask: Task<Void, Never>?
    /// Default destination counts as chosen (grilling Q19) — never nil in practice.
    @Published var destination: URL? = WizardModel.defaultDestination
    // Screen 5: independent checkboxes. "The last 10 photos" is the
    // preselected default; "This year" is selectedYears = [currentYear].
    @Published private(set) var latestSelected = true
    @Published private(set) var selectedYears: Set<Int> = []
    /// No UI on the mockup's checkbox screen (the 10/50/100/All chips were
    /// dropped); kept per confirmed plan for the real-ops count cap.
    @Published private(set) var exportCount: Int? = WizardModel.recentPhotosLimit
    @Published private(set) var run: RunState = .idle
    /// Why the last copy stopped (or nil): shown on Step 4's ready state.
    /// Cleared at each start and by "Start again".
    @Published private(set) var lastRunError: String?
    /// Cancel-result capture (M5.1): the progress counts at the moment the
    /// user cancelled — the Step 4 dialog reads "N of M copied". Cleared by
    /// the dialog's OK and at each start (and by "Start again").
    @Published private(set) var cancelResult: (done: Int, total: Int)?
    /// The estimate frozen at run start (FB1.1) — the progress ETA reads
    /// this, not the live scope walk (no O(n²) main-thread re-walk per
    /// transfer tick, and no live-count drift mid-run).
    private(set) var runEstimateMinutes = 0

    // Step 5 deletion state (Q28/Q29/Q32; the screen work is M8).
    enum DeleteState {
        case idle
        case running(done: Int, total: Int)
        case finished(deleted: Int, notDeleted: Int)
    }

    /// The photos this run copied (DeviceSource download, or the demo's
    /// simulated list) — the delete candidates. Set when the copy ends
    /// (complete or stopped; a stopped run keeps the files done before the
    /// stop), cleared by startExport()/resetForNewRun() (Checkpoint 1).
    @Published private(set) var copiedFiles: [CopiedFile] = []
    @Published private(set) var deleteState: DeleteState = .idle
    /// Short failure text for the deletion, in the lastRunError style.
    @Published private(set) var lastDeleteError: String?  // set by deletion events (M8 renders)
    /// The per-photo short reasons of the deletion's not-deleted files —
    /// the Step 5 result groups them (empty until a deletion finishes).
    @Published private(set) var notDeletedReasons: [String] = []

    private var deleteTask: Task<Void, Never>?

    /// Fictional per-year photo counts. All four sum to 62,539 — the same
    /// whole-device total the Summary shows.
    static let yearCounts: [Int: Int] = [2026: 4_812, 2025: 11_234, 2024: 18_976, 2023: 27_517]
    static let currentYear = 2026

    /// How many recent photos the "last photos" selection covers (Step 2).
    static let recentPhotosLimit = 10

    // MARK: - Device mode (Q22: real phone always; OFFLOAD_DEVICE forces demo)

    /// Real phone is the default (Q22): `OFFLOAD_DEVICE` unset or "real" →
    /// real; any other value ("off" in tests/CI and the demo app) → demo,
    /// byte-for-byte. The in-app toggle and the `offload.deviceMode` pref
    /// are gone — env is the only override. Fixed at launch.
    let usesRealDevice: Bool

    /// The demo (fiction) device name.
    static let fictionDeviceName = "iPhone 13 Pro"

    /// Real device plumbing (real mode only; nil in demo): the browser
    /// source starts at init in real mode, later on first toggle-to-real
    /// (a demo launch creates nothing); reused across toggles and "Export
    /// more" restarts, stopped at deinit. start()/stop() are a restartable
    /// pair (IC2 era).
    private var deviceSource: DeviceSource?
    private var deviceCancellable: AnyCancellable?

    init() {
        #if OFFLOAD_APP_STORE
        usesRealDevice = true
        ensureDeviceSource().start()
        #else
        // Q22 resolution: unset env or "real" → real; any other value → demo.
        // Snapshot mode (OFFLOAD_SNAPSHOT_* set) always uses the demo state.
        if Snapshot.current != nil {
            usesRealDevice = false
        } else {
            usesRealDevice = ProcessInfo.processInfo.environment["OFFLOAD_DEVICE"]
                .map { $0 == "real" } ?? true
        }
        if usesRealDevice {
            ensureDeviceSource().start()
        } else {
            // Demo is connected from launch (the 5-step Step 1 has only
            // "Refresh" — there is no in-app connect button anymore).
            deviceConnected = true
        }
        if let snap = Snapshot.current, let target = Step(rawValue: snap.step) {
            applySnapshotScenario(snap.scenario)
            applySnapshotStep(target)
        }
        #endif
    }

    #if !OFFLOAD_APP_STORE
    /// Snapshot mode only: states the demo cannot reach on its own — the
    /// real-mode scanning label (a scanning phone has no selection yet) and
    /// an empty selection (Continue's disabled reason).
    private func applySnapshotScenario(_ scenario: String?) {
        switch scenario {
        case "scanning":
            isScanning = true
            clearSelection()
        case "empty":
            clearSelection()
        case "refreshing":
            isRefreshing = true
        default:
            break
        }
    }

    /// Snapshot mode only: land on the requested step through the normal
    /// navigation gates. Step 5 needs a finished copy, so it gets the demo
    /// run's completed state (simulated copied files) before moving on.
    private func applySnapshotStep(_ target: Step) {
        if target == .confirm {
            runEstimateMinutes = estimatedMinutes
            let total = scopeTotal
            run = .finished(ExportSummary(
                exported: total,
                failed: 0,
                total: total,
                errorLogURL: MockEngine.demoFolderURL.appendingPathComponent("export_errors.log")
            ))
            // An empty/scanning scenario clears the selection (total 0);
            // MockEngine.simulatedCopiedFiles traps on a 0 range.
            copiedFiles = total > 0 ? MockEngine.simulatedCopiedFiles(displayTotal: total) : []
        }
        // Walk through the normal gates, but never loop without progress:
        // a closed gate (e.g. step 5 with the empty scenario stops at step 2)
        // ends the walk, and the counter is the hard bound.
        var remaining = Step.confirm.rawValue - Step.connect.rawValue
        while step.rawValue < target.rawValue, remaining > 0 {
            let before = step
            next()
            if step == before { break }
            remaining -= 1
        }
    }
    #endif

    deinit {
        // Nonisolated cleanup; the model deinits on the main thread
        // (@StateObject teardown), so the isolated hop below is safe.
        MainActor.assumeIsolated {
            deviceSource?.stop()
        }
    }

    /// Mirror the browser snapshot into the chrome fields (the sink exists
    /// only in real mode).
    private func applyDeviceSnapshot(_ snap: DeviceSnapshot) {
        deviceConnected = snap.connected
        deviceLocked = snap.locked
        if let name = snap.deviceName, !name.isEmpty { deviceName = name }
        devicePhotoCount = snap.photoCount
        deviceVideoCount = snap.videoCount
        deviceTotalBytes = snap.totalBytes
        deviceYearRange = snap.yearRange
        deviceCatalogReady = snap.catalogReady
        isScanning = snap.connected && !snap.locked && !snap.catalogReady && !snap.catalogFailed
        deviceRefreshing = snap.refreshing
        finishRefreshIfReady()
    }

    /// The real browser, created on first need (a demo launch has none) and
    /// reused across runs; start()/stop() are the restart pair.
    private func ensureDeviceSource() -> DeviceSource {
        if let source = deviceSource { return source }
        let source = DeviceSource()
        deviceSource = source
        deviceCancellable = source.$snapshot.sink { [weak self] in
            self?.applyDeviceSnapshot($0)
        }
        return source
    }
    /// Step 1 "Refresh" (Q23/M4.5): the source decides — a present camera
    /// re-opens its session in place (no lossy browser restart); otherwise
    /// the browser restarts its scan. Demo is a no-op (the fiction phone
    /// stays connected). The busy flag stays on for at least 700 ms (both
    /// modes show feedback) and, in real mode, until the device-side
    /// refresh and any catalog enumeration finish; a click while refreshing
    /// is ignored.
    func refreshDevices() {
        guard !isRefreshing else { return }
        isRefreshing = true
        refreshMinimumElapsed = false
        if usesRealDevice { ensureDeviceSource().refresh() }
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            self?.refreshMinimumElapsed = true
            self?.finishRefreshIfReady()
        }
    }

    /// End the Refresh busy state once the minimum beat has passed and, in
    /// real mode, the device side is quiet: the refresh request is done
    /// (DeviceSnapshot.refreshing) and no catalog enumeration is pending
    /// (isScanning). Demo has no device side and clears at the beat.
    private func finishRefreshIfReady() {
        guard isRefreshing, refreshMinimumElapsed else { return }
        guard !usesRealDevice || (!deviceRefreshing && !isScanning) else { return }
        isRefreshing = false
    }

    static var devicePhotos: Int { yearCounts.values.reduce(0, +) } // 62,539 — stays consistent with yearCounts
    static let deviceVideos = 1_842
    static let deviceSizeGB = 84
    static let deviceYearRange = 2018 ... 2026
    /// ~540 photos/min, rounded up (same rate as the scope estimate).
    static var deviceExportMinutes: Int { exportMinutes(for: devicePhotos) }

    /// Default destination (Q24): ~/Pictures/Offload — the folder itself;
    /// the app creates it on first use (startExport, Q-D).
    static let defaultDestination = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Pictures", isDirectory: true)
        .appendingPathComponent("Offload", isDirectory: true)

    /// The copy target (Q24): the destination itself — no `<base>/Offload`
    /// suffix anymore. In real mode this is the engine's exportBase (the
    /// engine writes <target>/YYYY/MM inside it).
    var exportTargetURL: URL? { destination }

    /// Path text without a trailing slash (URLs of directory targets keep one).
    /// Abbreviates the user's home directory as `~`, including the sandbox
    /// container home, so the default shows as `~/Pictures/Offload`.
    static func displayPath(_ url: URL) -> String {
        var path = url.path(percentEncoded: false)
        while path.count > 1 && path.hasSuffix("/") { path.removeLast() }
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if path == home { return "~" }
        if path.hasPrefix(home + "/") {
            path = "~" + path.dropFirst(home.count)
        }
        return path
    }

    /// Path text abbreviated under the home directory (for the suggested default).
    static func homeRelativePath(_ url: URL) -> String {
        displayPath(url)
    }

    // MARK: - Selection (screen 5)

    /// The destination "setter path" (brief M4): records the folder and
    /// invalidates a completed copy's result.
    func setDestination(_ url: URL?) {
        destination = url
        resetFinishedRun()
    }

    /// Selection/destination changes after a completed copy void its
    /// result — Step 4 returns to the ready state with the Export button.
    private func resetFinishedRun() {
        if case .finished = run {
            run = .idle
        }
    }

    func setLatestSelected(_ on: Bool) {
        latestSelected = on
        resetFinishedRun()
    }

    /// Independent checkbox semantics — year checks leave the last-10 box alone.
    func toggleYear(_ year: Int) {
        if !selectedYears.insert(year).inserted {
            selectedYears.remove(year)
        }
        resetFinishedRun()
    }

    /// Footer's "Clear selection": everything off (Continue disables on empty).
    func clearSelection() {
        latestSelected = false
        selectedYears = []
        resetFinishedRun()
    }

    /// Photos the current selection matches.
    /// - Real-device mode (env or the in-app pref): the LIVE phone-catalog count
    ///   (DeviceSource.selectionCount — same walk semantics as the IC2
    ///   download prep). Catalog mid-enumeration shows the live count as-is
    ///   (possibly 0 → Continue stays disabled). Empty selection → 0.
    /// - Real-engine mode (OFFLOAD_ENGINE=real, Mac libraries): STILL the
    ///   fictional yearCounts — an engine-side count API is the later
    ///   bridge; no PHAsset fetches are invented here.
    private var deviceSelection: DeviceSelection {
        latestSelected
            ? .latest(exportCount ?? Self.recentPhotosLimit)
            : .years(selectedYears.sorted())
    }

    /// Live stats for the current selection in real-device mode.
    var selectionStats: SelectionStats? {
        guard usesRealDevice, let source = deviceSource else { return nil }
        return source.selectionStats(for: deviceSelection)
    }

    var scopeTotal: Int {
        if usesRealDevice, let source = deviceSource {
            return source.selectionCount(for: deviceSelection)
        }
        #if OFFLOAD_APP_STORE
        return 0
        #else
        return (latestSelected ? Self.recentPhotosLimit : 0) + selectedYears.reduce(0) { $0 + (Self.yearCounts[$1] ?? 0) }
        #endif
    }

    /// ~540 photos/min, rounded up — the transfer-rate fiction stays for
    /// now; in real-device mode the SCALE it applies to is the real count.
    var estimatedMinutes: Int { Self.exportMinutes(for: scopeTotal) }

    static func exportMinutes(for photos: Int) -> Int {
        max(1, Int((Double(photos) / 540).rounded(.up)))
    }

    /// "1 min" for one minute, "N mins" for more — one place for the app.
    static func minutesText(_ minutes: Int) -> String {
        minutes == 1 ? "1 min" : "\(minutes) mins"
    }

    static func sizeText(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    static func yearRangeText(_ range: ClosedRange<Int>) -> String {
        range.lowerBound == range.upperBound
            ? "\(range.lowerBound)"
            : "\(range.lowerBound)–\(range.upperBound)"
    }

    // MARK: - Step 4 run-state helpers (the Status ticks and footer gates)

    /// The copy is running (Q21/Q-B: Step 4 hides its idle controls).
    var runInProgress: Bool {
        if case .running = run { return true }
        return false
    }

    /// The copy completed (Q21: Continue is off until the copy is complete).
    var copyDone: Bool {
        if case .finished = run { return true }
        return false
    }

    /// Step 5's gate (Q29/Q31/Q34): device paths only — the Mac-library
    /// mode (OFFLOAD_ENGINE=real with no phone) keeps Delete grey. Needs
    /// the finished copy, its copied list, and a connected phone (Q34: a
    /// locked phone is accepted — it permits deletion while locked).
    var canDelete: Bool {
        guard copyDone, !copiedFiles.isEmpty, deviceConnected else { return false }
        guard case .idle = deleteState else { return false }
        #if OFFLOAD_APP_STORE
        return deviceSource != nil
        #else
        return usesRealDevice || !Self.usesRealEngine
        #endif
    }

    /// The deletion is running (Q32: no Cancel — Step 5's footer is inert
    /// while it lasts).
    var deleteInProgress: Bool {
        if case .running = deleteState { return true }
        return false
    }

    /// Step 4's ready state (Q21): idle and the selection feeds a copy.
    var readyToExport: Bool {
        if case .idle = run { return scopeTotal > 0 }
        return false
    }

    /// The five Status ticks (Q-E, one place): 1 cable connected (green or
    /// yellow — locked counts), 2/3 the user moved past those steps this
    /// run, 4 the copy finished, 5 the deletion finished with no failures.
    var checklistDone: [Bool] {
        var deleteDone = false
        if case let .finished(deleted, notDeleted) = deleteState {
            deleteDone = notDeleted == 0 && deleted > 0
        }
        return [
            deviceConnected,
            highestStep.rawValue > Step.photos.rawValue,
            highestStep.rawValue > Step.destination.rawValue,
            copyDone,
            deleteDone,
        ]
    }

    // MARK: - Navigation

    /// The footer primary button's gate — one source for the footer button
    /// and the Wizard menu's Continue item. Steps 1–4 continue (Step 1:
    /// connected and unlocked; Step 2: non-empty selection; Step 4: copy
    /// finished); Step 5's primary is "Export more", whose only gate is
    /// `deleteInProgress`.
    var primaryEnabled: Bool {
        switch step {
        case .connect: deviceConnected && !deviceLocked
        case .photos: scopeTotal > 0
        case .progress: copyDone
        case .destination, .confirm: true
        }
    }

    /// Back is live on Steps 2–5 — off on Step 1 (no earlier screen), off on
    /// Step 4 while the copy runs (brief; Q20–Q27), and off while the
    /// deletion runs (Q32: Step 5's chrome is inert then). The footer and
    /// the Wizard menu read this one gate.
    var canGoBack: Bool {
        if deleteInProgress { return false }
        switch step {
        case .connect: return false
        case .progress: return !runInProgress
        default: return true
        }
    }

    func back() {
        guard canGoBack, let previous = Step(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    /// Continue on the current step. Gates mirror the per-screen button
    /// disabling; the button is the primary gate, this guards behind it.
    /// Step 2 needs a non-empty selection, destination has no gate — the
    /// default counts as chosen (Q19), Step 4 continues only after the copy
    /// finished (Q21).
    func next() {
        switch step {
        case .connect: guard deviceConnected, !deviceLocked else { return }
        case .photos: guard scopeTotal > 0 else { return }
        case .progress: guard copyDone else { return }
        default: break
        }
        guard let nextStep = Step(rawValue: step.rawValue + 1) else { return }
        highestStep = nextStep // next() only moves forward
        step = nextStep
    }

    // MARK: - Export (Step 4)

    #if !OFFLOAD_APP_STORE
    /// Engine switch: `OFFLOAD_ENGINE=real` runs the real engine; unset or any
    /// other value keeps the mock, so plain `swift run` behaves exactly as
    /// before. Read once, at first export.
    private static let usesRealEngine =
        ProcessInfo.processInfo.environment["OFFLOAD_ENGINE"] == "real"
    #endif

    func startExport() {
        guard case .idle = run, scopeTotal > 0, let exportBase = exportTargetURL else { return }
        lastRunError = nil
        cancelResult = nil
        // A fresh copy resets the deletion state and the candidate list.
        copiedFiles = []
        deleteState = .idle
        lastDeleteError = nil
        // Q-D: the destination folder exists before any engine runs (the
        // default ~/Pictures/Offload and Browse picks alike). Non-fatal: a
        // failure shows up as per-file errors in the summary, never a crash.
        if !FileManager.default.fileExists(atPath: exportBase.path) {
            try? FileManager.default.createDirectory(at: exportBase, withIntermediateDirectories: true)
        }
        #if !OFFLOAD_APP_STORE
        guard let selection = librarySelection else { return }
        let request = ExportRequest(exportBase: exportBase, selection: selection)
        #endif
        // Freeze the progress ETA once per run (FB1.1): one scope walk here,
        // not one per transfer tick. Same number outside device mode anyway.
        runEstimateMinutes = estimatedMinutes
        exportTask = Task {
            do {
                let summary: ExportSummary
                if usesRealDevice, let source = deviceSource {
                    summary = try await source.download(
                        selection: latestSelected ? DeviceSelection.latest(exportCount ?? Self.recentPhotosLimit) : .years(selectedYears.sorted()),
                        target: exportBase
                    ) { [weak self] event in
                        self?.handleEvent(event)
                    }
                    copiedFiles = source.copiedFiles // the copy's result: the delete candidates (IC3)
                } else {
                    #if OFFLOAD_APP_STORE
                    throw DeviceDownloadError.cameraUnavailable
                    #else
                    if Self.usesRealEngine {
                        summary = try await PhotosExportCore.exportAssets(request) { [weak self] event in
                            self?.handleEvent(event)
                        }
                        copiedFiles = [] // Mac-library copies leave Delete grey (Q31)
                    } else {
                        summary = try await MockEngine.exportAssets(request, limit: scopeTotal) { [weak self] event in
                            self?.handleEvent(event)
                        }
                        copiedFiles = MockEngine.simulatedCopiedFiles(displayTotal: scopeTotal)
                    }
                    #endif
                }
                run = .finished(summary) // stays on Step 4: the completed state owns the screen
            } catch {
                // A stopped copy still owns its downloaded/skip-existing files
                // (IC3): the device path keeps the list on the source.
                if usesRealDevice, let source = deviceSource {
                    copiedFiles = source.copiedFiles
                }
                // Cancellation (or a fatal engine error): back to Step 4's ready
                // state (the Export button shows again; Q-B). A cancel is the
                // user's own act, not an error — no stop message for it.
                run = .idle
                if !Task.isCancelled {
                    lastRunError = (error as? DeviceDownloadError) == .phoneLocked
                        ? "The copy stopped: the phone is locked. Unlock it, then press Export again."
                        : "The copy stopped. Press Export to try again."
                }
            }
        }
    }

    #if !OFFLOAD_APP_STORE
    private var librarySelection: YearSelection? {
        // The Mac library uses the current year for the latest selection.
        // The demo uses the wizard's displayed count for that selection.
        if latestSelected { return .currentYear }
        let years = selectedYears.sorted()
        if years.count == 1 { return .year(years[0]) }
        guard let first = years.first, let last = years.last else { return nil }
        return .range(start: first, end: last)
    }
    #endif

    /// "Cancel" (M5.1): stop at once — the task cancel plus, on the device
    /// path, the ICC transfer abort (the mock keeps the task cancel only).
    /// Not an error: lastRunError stays nil (the catch's Task.isCancelled
    /// rule); the counts at this moment feed the Step 4 result dialog.
    func cancelExport() {
        if case .running(let done, let total) = run {
            cancelResult = (done, total)
        }
        exportTask?.cancel()
        if usesRealDevice, let source = deviceSource {
            source.cancelDownload()
        }
    }

    /// The result dialog's OK: the ready state is clean again.
    func acknowledgeCancel() {
        cancelResult = nil
    }

    private func handleEvent(_ event: ExportEvent) {
        switch event {
        case .started(let total):
            run = .running(done: 0, total: total)
        case .assetExported(let index, let total, _):
            // The engine emits 0-based indices; `done` is 1-based.
            run = .running(done: index + 1, total: total)
        case .assetFailed:
            break // The run continues and the summary carries the failure count.
        #if !OFFLOAD_APP_STORE
        case .warning:
            break
        #endif
        }
    }

    /// Progress screen's ETA: the selection estimate frozen at run start
    /// (FB1.1: per-tick re-renders read the stored capture — no per-item
    /// catalog walk on main, and the number can't drift mid-run). Idle
    /// falls back to the live computed estimate (no own pacing model; the
    /// rate-fiction note above applies).
    var etaMinutes: Int {
        switch run {
        case .idle: estimatedMinutes
        case .running, .finished: runEstimateMinutes
        }
    }

    // MARK: - Deletion (Step 5; Q28/Q29/Q32 — the screen work is M8)

    /// Real path: DeviceSource.deleteExported (ONE requestDeleteFiles
    /// request, Q32). Demo path (OFFLOAD_DEVICE=off): the MockEngine drives
    /// the same events with a simulated run (Q29; no ImageCaptureCore).
    func startDeletion() {
        guard canDelete else { return }
        lastDeleteError = nil
        let copied = copiedFiles
        if usesRealDevice {
            guard let source = deviceSource else { return }
            deleteTask = Task {
                for await event in source.deleteExported(copied) {
                    handleDeleteEvent(event)
                }
            }
        } else {
            #if !OFFLOAD_APP_STORE
            deleteTask = Task {
                for await event in MockEngine.simulatedDeletion(copied) {
                    handleDeleteEvent(event)
                }
            }
            #endif
        }
    }

    private func handleDeleteEvent(_ event: DeleteEvent) {
        switch event {
        case .started(let total):
            deleteState = .running(done: 0, total: total)
        case .progress(let done, let total):
            deleteState = .running(done: done, total: total)
        case .finished(let deleted, let notDeleted):
            deleteState = .finished(deleted: deleted.count, notDeleted: notDeleted.count)
            notDeletedReasons = notDeleted.map(\.reason)
        case .failed(let reason):
            lastDeleteError = reason
            deleteState = .idle
        }
    }

    // MARK: - Fresh run (Start again, Step 5)

    /// "Start again" (Q20): full reset to a fresh run — defaults restored,
    /// back to Step 1 (nothing kept).
    func resetForNewRun() {
        exportTask?.cancel()
        refreshTask?.cancel()
        isRefreshing = false
        refreshMinimumElapsed = false
        deviceRefreshing = false
        run = .idle
        lastRunError = nil
        cancelResult = nil
        // The deletion state and its candidate list reset with the run.
        copiedFiles = []
        deleteState = .idle
        lastDeleteError = nil
        notDeletedReasons = []
        latestSelected = true
        selectedYears = []
        destination = Self.defaultDestination
        highestStep = .connect
        step = .connect
    }

    private var exportTask: Task<Void, Never>?
}
