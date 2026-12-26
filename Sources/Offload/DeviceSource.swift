import Foundation
import ImageCaptureCore
import OffloadKit
import UniformTypeIdentifiers

#if OFFLOAD_APP_STORE
enum ExportEvent {
    case started(total: Int)
    case assetExported(index: Int, total: Int, isVideo: Bool)
    case assetFailed(index: Int, total: Int, isVideo: Bool, summary: String)
}

struct ExportSummary {
    let exported: Int
    let failed: Int
    let total: Int
    let errorLogURL: URL
}
#else
import PhotosExportCore
#endif

/// One device seen through the ImageCaptureCore browser — the wizard's
/// real-mode truth (IC1). Photo/video split falls out of item UTIs for free;
/// total bytes and the capture-year range come from the loaded catalog.
struct DeviceSnapshot {
    var connected = false
    /// Session open failed with ICC -9943 — the phone is locked (Step 1's
    /// yellow-dot state); false in the demo's empty snapshot.
    var locked = false
    var deviceName: String?
    /// Photo/video split of `camera.mediaFiles` (folders excluded; audio is
    /// neither): 0 while the session opens / enumerates — nothing is
    /// fabricated meanwhile; the completed-catalog signal is the final word.
    var photoCount = 0
    var videoCount = 0
    /// The complete content catalog arrived (`deviceDidBecomeReady`): the
    /// counts are final from here on; before it they are still enumerating.
    var catalogReady = false
    /// The session opened with an error other than the lock one — the
    /// catalog never arrives, so the scanning label must not promise it.
    var catalogFailed = false
    /// Sum of photo and video byte sizes from the loaded catalog; 0 when
    /// unknown. Shown only after the catalog completes.
    var totalBytes: Int64 = 0
    /// Capture-year span of photo and video items; nil when no dates.
    var yearRange: ClosedRange<Int>?
    /// A Refresh request is in flight on the browser or the session
    /// (DeviceSource.refresh): the busy state ends on the open result, a
    /// removal, stop, catalog ready, or the no-camera fallback timer.
    var refreshing = false
}

/// Live stats for a screen-5 selection (real-device mode).
struct SelectionStats {
    let count: Int
    let videoCount: Int
    let totalBytes: Int64
    let yearRange: ClosedRange<Int>?

    static let empty = SelectionStats(count: 0, videoCount: 0, totalBytes: 0, yearRange: nil)
}

/// Real iPhone discovery (OFFLOAD_DEVICE=real): ICDeviceBrowser over USB
/// cameras; the first ICCameraDevice gets an open session (which triggers the
/// phone-side "Allow This Device to Access Photos and Videos" prompt — the
/// user's native approval); counts read `camera.mediaFiles` at each publish —
/// batch boundaries (didAdd/didRemove, catalog completion), never per-frame.
/// The only ImageCaptureCore import in this target (IC1 contract).
///
/// Threading: ICC delegate callbacks can arrive off-main — every callback
/// hops to the main actor before touching state. ICDevice delegates are
/// `assign` (not retained), so `stop()` nils them before teardown.
@MainActor
final class DeviceSource: NSObject, ObservableObject {
    @Published private(set) var snapshot = DeviceSnapshot()

    private var browser: ICDeviceBrowser?
    private var camera: ICCameraDevice?
    /// Photos of the current copy that have their folder copy on disk
    /// (downloaded or skip-existing M5.1). Failed files never join. The
    /// wizard reads it when the copy ends — complete or stopped, so a run
    /// stopped early still delivers the files done before the stop (IC3).
    private(set) var copiedFiles: [CopiedFile] = []
    /// Set by the last session-open error (ICC -9943); cleared by a clean
    /// open, a removal, or stop(). Read only in publishSnapshot.
    private var sessionLocked = false
    /// Complete catalog delivered (deviceDidBecomeReady); cleared when the
    /// camera comes and goes or the source stops.
    private var catalogReady = false
    /// The session opened with an error other than the lock one: the
    /// catalog will not arrive; cleared by a clean open, removal, or stop.
    private var sessionOpenFailed = false
    /// A real Refresh request is pending (Step 1 Refresh); read only in
    /// publishSnapshot. Cleared by the session open result, a removal, stop,
    /// catalog ready, or the no-camera fallback timer.
    private var refreshInFlight = false
    /// No-camera refresh fallback: a browser with no camera never fires a
    /// session callback, so the busy state would never end.
    private var refreshFallbackTimer: Timer?
    /// Completion outlet of the live download run (nil between runs); the
    /// download loop consumes it, and teardown/removal finish() it.
    private var downloadStream: AsyncStream<DownloadResult>.Continuation?
    /// Locked-phone session-open retry (M4.5-a): alive only while the phone
    /// is connected and locked; unlock/removal/stop each kill it.
    private var lockRetryTimer: Timer?
    // Delete state (IC3; Q32: ONE request per run, no cancel in this version).
    private var deleteStream: AsyncStream<DeleteEvent>.Continuation?
    /// Short reasons per phone file name, from the deleteFailed reports.
    private var deleteFailReasons: [String: String] = [:]
    /// The request's file names — the filter that keeps foreign catalog
    /// removals from counting as deletion progress.
    private var pendingDeleteNames: Set<String> = []
    private var deleteRemovedCount = 0
    private var deleteRequestedTotal = 0
    /// The request's file list in order — the per-photo reasons report in
    /// the order the user saw them (a Set's order would be arbitrary).
    private var deleteRequestedNames: [String] = []

    /// One iPhone is the shape of the product; extra cameras stay ignored.
    /// The default browsedDeviceTypeMask already covers USB-attached cameras
    /// (camera type + local/shared location bits, per Apple's docs) — the
    /// Swift enum import cannot express the ObjC OR-d mask otherwise.
    func start() {
        guard browser == nil else { return }
        let browser = ICDeviceBrowser()
        browser.delegate = self
        browser.start()
        self.browser = browser
    }

    /// Idempotent stop — the single teardown path (model deinit); "Export
    /// more" restarts reuse the one browser. Delegates are nil'd before the
    /// framework objects are released (ICDevice delegates are assign).
    func stop() {
        clearRefresh()
        lockRetryTimer?.invalidate()
        lockRetryTimer = nil
        browser?.delegate = nil
        camera?.delegate = nil
        camera?.requestCloseSession()
        camera = nil
        browser?.stop()
        browser = nil
        downloadStream?.finish() // aborts a run in progress
        downloadStream = nil
        sessionLocked = false
        catalogReady = false
        sessionOpenFailed = false
        snapshot = DeviceSnapshot()
    }

    // MARK: - Main-actor handlers (delegate bridge targets)

    /// Step 1 "Refresh" (M4.5-b): a present camera re-opens its session in
    /// place — never the lossy browser restart; restart is for scanning
    /// anew when no camera is present (the launch path). Sets `refreshing`
    /// until the open result / removal / stop ends it; the no-camera restart
    /// gets a 2 s fallback timer so "No phone found" does not stay busy.
    func refresh() {
        guard !refreshInFlight else { return }
        if let camera {
            refreshInFlight = true
            publishSnapshot()
            camera.requestOpenSession()
        } else {
            stop()
            refreshInFlight = true
            start()
            publishSnapshot()
            let timer = Timer(timeInterval: 2, repeats: false) { [weak self] _ in
                Self.onMain { self?.finishRefresh() }
            }
            RunLoop.main.add(timer, forMode: .default)
            refreshFallbackTimer = timer
        }
    }

    /// Clears the refresh state without publishing (the caller publishes
    /// after its own state changes).
    private func clearRefresh() {
        refreshInFlight = false
        refreshFallbackTimer?.invalidate()
        refreshFallbackTimer = nil
    }

    /// The no-camera fallback timer fired: end the busy state and publish.
    private func finishRefresh() {
        guard refreshInFlight else { return }
        clearRefresh()
        publishSnapshot()
    }

    private func cameraAdded(_ device: ICDevice) {
        guard camera == nil, let camera = device as? ICCameraDevice else { return }
        self.camera = camera
        camera.delegate = self
        catalogReady = false
        sessionOpenFailed = false
        camera.requestOpenSession()
        publishSnapshot()
    }

    private func cameraRemoved(_ device: ICDevice) {
        guard camera != nil, device === camera else { return }
        camera = nil
        clearRefresh()
        sessionLocked = false
        catalogReady = false
        sessionOpenFailed = false
        lockRetryTimer?.invalidate()
        lockRetryTimer = nil
        downloadStream?.finish() // a run in progress aborts with its stream
        downloadStream = nil
        // A mid-run unplug reports as a deletion failure (the same shape as
        // the copy path); the phone-side request dies with the session.
        if let deleteStream {
            deleteStream.yield(.failed(reason: "The deletion stopped: the phone disconnected."))
            deleteStream.finish()
            self.deleteStream = nil
        }
        pendingDeleteNames = []
        publishSnapshot()
    }

    /// ICC -9943 ("Please unlock …"): the session opened with the phone
    /// locked; a clean open (nil error) clears it.
    /// M4.5 (Apple-docs evidence): the passcode state is the access
    /// restriction — icAccessRestrictedAppleDevice; isLocked only means
    /// "no deletion of any asset".
    private var polledDeviceLocked: Bool {
        camera?.isAccessRestrictedAppleDevice == true
    }

    private static func isPhoneLockedError(_ error: (any Error)?) -> Bool {
        guard let nsError = error as? NSError else { return false }
        return nsError.domain == "com.apple.ImageCaptureCore" && nsError.code == -9943
    }

    /// M4.5-a: while connected and locked, re-open the session every few
    /// seconds so unlocking the phone turns the state green with no click.
    /// The timer dies on unlock (didOpenSessionWithError), removal
    /// (cameraRemoved) and stop().
    private static let lockRetryInterval: TimeInterval = 3

    private func scheduleLockRetry() {
        lockRetryTimer?.invalidate()
        lockRetryTimer = nil
        guard sessionLocked, camera != nil else { return }
        let timer = Timer(timeInterval: Self.lockRetryInterval, repeats: true) { [weak self] _ in
            Self.onMain { self?.retryLockOpen() }
        }
        RunLoop.main.add(timer, forMode: .default)
        lockRetryTimer = timer
    }

    private func retryLockOpen() {
        guard sessionLocked, camera != nil else {
            lockRetryTimer?.invalidate()
            lockRetryTimer = nil
            return
        }
        camera?.requestOpenSession()
    }

    private static func mediaKind(_ item: ICCameraItem) -> MediaKind {
        guard let uti = item.uti, let type = UTType(uti) else { return .other }
        if type.conforms(to: .movie) { return .video }
        if type.conforms(to: .image) { return .photo }
        return .other
    }

    private func publishSnapshot() {
        var snap = DeviceSnapshot()
        snap.connected = camera != nil
        // M4.5: launch-time locked case — a phone locked before the app
        // started opens its session with no -9943 error, so the polled
        // device flag joins the error-derived one. Property per Apple docs:
        // access restriction (the passcode gate), not isLocked.
        snap.locked = sessionLocked || polledDeviceLocked
        snap.catalogReady = catalogReady
        snap.catalogFailed = sessionOpenFailed
        snap.refreshing = refreshInFlight
        if let camera {
            snap.deviceName = camera.name ?? camera.productKind ?? "iPhone"
            // One walk per publish; publishes are batch-boundary events, so
            // this stays at batch cost even for the full 2,425-item catalog.
            let mediaFiles = camera.mediaFiles ?? []
            var sizes: [Int] = []
            var dates: [Date] = []
            for item in mediaFiles {
                switch Self.mediaKind(item) {
                case .photo:
                    snap.photoCount += 1
                case .video:
                    snap.videoCount += 1
                case .other:
                    continue
                }
                if let file = item as? ICCameraFile {
                    sizes.append(Int(file.fileSize))
                    if let date = file.creationDate { dates.append(date) }
                }
            }
            snap.totalBytes = DeviceFacts.totalBytes(sizes)
            snap.yearRange = DeviceFacts.yearRange(dates)
        }
        snapshot = snap
    }

    // MARK: - Download (IC2: real device source)

    /// Downloads the selection into `target/YYYY/MM` (capture date, native
    /// camera filenames) and drives the wizard's existing event stream.
    /// Sequential: one ICC transfer in flight, next issued on completion —
    /// ICC serializes over USB anyway; abort/cancellation stay trivial.
    func download(
        selection: DeviceSelection,
        target: URL,
        onEvent: @escaping (ExportEvent) -> Void
    ) async throws -> ExportSummary {
        guard let camera, camera.hasOpenSession, let mediaFiles = camera.mediaFiles else {
            // Breadcrumb: camera/session gone at export time (unplug or the
            // locked-phone teardown) — throws into the wizard's catch.
            throw DeviceDownloadError.cameraUnavailable
        }
        // A fresh copy rebuilds the delete candidate list from zero (IC3).
        copiedFiles = []

        // Prep: photo/video media only (mediaFiles also carries audio);
        // missing creation date → skipped (never crashed, never attempted);
        // destination YYYY/MM from the capture date; ICC saves with the
        // item's native filename (ICSaveAsFilename not set).
        let catalog: [(file: ICCameraFile, item: CatalogItem)] = mediaFiles.compactMap { raw in
            guard let file = raw as? ICCameraFile else { return nil }
            return (file, CatalogItem(
                name: file.name ?? "",
                kind: Self.mediaKind(raw),
                creationDate: file.creationDate
            ))
        }
        let selected = SelectionRules.selectedIndices(of: catalog.map(\.item), selection: selection)
        var preparedItems: [(file: ICCameraFile, isVideo: Bool, date: Date, directory: URL)] = []
        for index in selected {
            let entry = catalog[index]
            guard let date = entry.item.creationDate,
                  let directory = SelectionRules.folderURL(target: target, date: date)
            else { continue }
            preparedItems.append((entry.file, entry.item.kind == .video, date, directory))
        }

        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        onEvent(.started(total: preparedItems.count))

        let (stream, continuation) = AsyncStream<DownloadResult>.makeStream()
        self.downloadStream = continuation
        defer {
            downloadStream = nil
            continuation.finish()
        }

        var iterator = stream.makeAsyncIterator()
        var exportedCount = 0
        var failedCount = 0
        var errorLines: [String] = []

        for (index, prepared) in preparedItems.enumerated() {
            try Task.checkCancellation()
            try FileManager.default.createDirectory(at: prepared.directory, withIntermediateDirectories: true)
            // M5.1 skip-existing: a same-name file already in the year/month
            // folder is done — no second download, the progress event
            // advances, never a failure (a rerun copies only what is missing).
            let name = prepared.file.name ?? ""
            if SelectionRules.isAlreadyCopied(name: name, in: prepared.directory) {
                exportedCount += 1
                // Skip-existing (M5.1) still means "the copy is on disk" —
                // it joins the delete candidate list (IC3).
                let url = prepared.directory.appendingPathComponent(name)
                copiedFiles.append(CopiedFile(phoneName: name, folderURL: url, folderSize: FileSize.at(url)))
                onEvent(.assetExported(index: index, total: preparedItems.count, isVideo: prepared.isVideo))
                continue
            }
            // Overwrite left off: rerun collisions surface as logged failures,
            // not silent overwrites (incremental mode is a later slice).
            _ = prepared.file.requestDownload(
                options: [.downloadsDirectoryURL: prepared.directory]
            ) { filename, error in
                Self.onMain {
                    // Late completions after a finish() are discarded by the
                    // finished stream — no continuation hazards.
                    continuation.yield(DownloadResult(saved: filename, error: error))
                }
            }
            guard let result = await iterator.next() else {
                // Device removed / teardown mid-run; CancellationError when
                // the wizard cancelled. An in-flight transfer may still land
                // its file in the folder — harmless leftover.
                throw Task.isCancelled ? CancellationError() : DeviceDownloadError.cameraUnavailable
            }
            if let error = result.error {
                failedCount += 1
                errorLines.append(
                    "\(Date()) device=download name=\(prepared.file.name ?? "?") dest=\(prepared.directory.path) \(error.localizedDescription)"
                )
                onEvent(.assetFailed(index: index, total: preparedItems.count, isVideo: prepared.isVideo, summary: error.localizedDescription))
                let nsError = error as NSError
                if nsError.domain == "com.apple.ImageCaptureCore", nsError.code == -9943 {
                    // IC2: the locked phone fails the run into the wizard's
                    // catch — the Export screen returns to its ready state.
                    throw DeviceDownloadError.phoneLocked
                }
            } else {
                exportedCount += 1
                // The downloaded copy joins the delete candidate list.
                let savedName = result.saved ?? (prepared.file.name ?? "?")
                let url = prepared.directory.appendingPathComponent(savedName)
                copiedFiles.append(CopiedFile(
                    phoneName: prepared.file.name ?? "?",
                    folderURL: url,
                    folderSize: FileSize.at(url)
                ))
                onEvent(.assetExported(index: index, total: preparedItems.count, isVideo: prepared.isVideo))
            }
        }

        let logURL = target.appendingPathComponent("export_errors.log")
        if failedCount > 0, !errorLines.isEmpty {
            try? errorLines.joined(separator: "\n").write(to: logURL, atomically: true, encoding: .utf8)
        }
        return ExportSummary(
            exported: exportedCount,
            failed: failedCount,
            total: preparedItems.count,
            errorLogURL: logURL
        )
    }

    // MARK: - Selection count (FB1: real numbers on the estimate line)

    /// Mid-run stop (M5.1): tells the phone to abort the transfer in flight
    /// (ICCameraDevice.cancelDownload per the SDK header); the task-level
    /// cancel stays the model's side. No-op without a camera/session.
    func cancelDownload() {
        guard let camera, camera.hasOpenSession else { return }
        camera.cancelDownload()
    }

    /// Live-catalog stats for a screen-5 selection — the estimator-side
    /// mirror of the IC2 download prep (same walk: photo/video media only,
    /// missing creation date skipped, never crash). Pull-style: the model
    /// calls this on need (a ~2.4K-item walk is bounded; no new publishes).
    /// Catalog 0/incomplete shows the live count as-is — never a placeholder.
    func selectionStats(for selection: DeviceSelection) -> SelectionStats {
        guard let camera, camera.hasOpenSession, let mediaFiles = camera.mediaFiles else {
            return .empty
        }
        let items = mediaFiles.compactMap { raw -> CatalogItem? in
            guard let file = raw as? ICCameraFile else { return nil }
            return CatalogItem(
                name: file.name ?? "",
                kind: Self.mediaKind(raw),
                creationDate: file.creationDate,
                phoneSize: Int(file.fileSize)
            )
        }
        let indices = SelectionRules.selectedIndices(of: items, selection: selection)
        var sizes: [Int] = []
        var dates: [Date] = []
        var videos = 0
        for index in indices {
            let item = items[index]
            if item.kind == .video { videos += 1 }
            sizes.append(item.phoneSize)
            if let date = item.creationDate { dates.append(date) }
        }
        return SelectionStats(
            count: indices.count,
            videoCount: videos,
            totalBytes: DeviceFacts.totalBytes(sizes),
            yearRange: DeviceFacts.yearRange(dates)
        )
    }

    func selectionCount(for selection: DeviceSelection) -> Int {
        selectionStats(for: selection).count
    }

    /// ICC callbacks arrive off-main; all state above is main-actor.
    private nonisolated static func onMain(_ body: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated(body)
        } else {
            Task { @MainActor in body() }
        }
    }

    // MARK: - Delete the copied photos (IC3; the screen work is M8)

    /// Deletes from the phone the photos whose folder copy passed the Q28
    /// check — ONE requestDeleteFiles call per run (Q32). Events mirror the
    /// copy stream; the completion ends the stream even when didRemove
    /// messages lag (M7.1 fact). Q32: no cancel in this version — the
    /// confirmation dialog is the protection.
    func deleteExported(_ copied: [CopiedFile]) -> AsyncStream<DeleteEvent> {
        let (stream, continuation) = AsyncStream<DeleteEvent>.makeStream()
        guard deleteStream == nil else {
            // The model gates a second run; this only guards state drift.
            continuation.yield(.failed(reason: "The deletion already runs."))
            continuation.finish()
            return stream
        }
        deleteStream = continuation
        deleteFailReasons = [:]
        pendingDeleteNames = []
        deleteRemovedCount = 0
        prepareDeleteRequest(copied, continuation: continuation)
        return stream
    }

    /// Q28: the phone file is found in the CURRENT list by exact name
    /// (exactly one match — zero or several is "not found on the phone"),
    /// then its ICCameraFile.fileSize must equal the folder file's CURRENT
    /// byte size. Copy-time references are never reused (Q32, M7.1 fact).
    private func prepareDeleteRequest(
        _ copied: [CopiedFile],
        continuation: AsyncStream<DeleteEvent>.Continuation
    ) {
        guard let camera, camera.hasOpenSession, let mediaFiles = camera.mediaFiles else {
            continuation.yield(.failed(reason: "The deletion stopped: the phone is not connected."))
            continuation.finish()
            deleteStream = nil
            return
        }
        var byName: [String: [ICCameraFile]] = [:]
        var phoneCatalog: [CatalogItem] = []
        for item in mediaFiles {
            if let file = item as? ICCameraFile {
                byName[file.name ?? "", default: []].append(file)
                phoneCatalog.append(CatalogItem(name: file.name ?? "", phoneSize: Int(file.fileSize)))
            }
        }
        let verification = DeleteRules.verify(copied: copied, phoneFiles: phoneCatalog)
        let verified = verification.verified.compactMap { byName[$0]?.first }
        let checkedOut = verification.notDeleted
        continuation.yield(.started(total: verified.count))
        guard !verified.isEmpty else {
            // Everything failed the check: nothing leaves the app (Q28).
            finishDelete(continuation: continuation, deleted: [], notDeleted: checkedOut)
            return
        }
        deleteRequestedNames = verified.compactMap { $0.name }
        pendingDeleteNames = Set(deleteRequestedNames)
        deleteRequestedTotal = verified.count
        _ = camera.requestDeleteFiles(
            verified,
            deleteFailed: { failures in
                Self.onMain {
                    for (reason, item) in failures {
                        self.deleteFailReasons[item.name ?? ""] = Self.deleteReasonText(reason)
                    }
                }
            },
            completion: { result, error in
                Self.onMain {
                    self.finishDeleteRequest(
                        result: result,
                        error: error,
                        checkedOut: checkedOut,
                        continuation: continuation
                    )
                }
            }
        )
    }

    /// The completion is the authority for the end (Q32): the per-file
    /// results decide, the deleteFailed reasons refine the texts, and the
    /// completion error (a whole-run failure) backs the leftovers.
    private func finishDeleteRequest(
        result: [ICDeleteResult: [ICCameraItem]],
        error: (any Error)?,
        checkedOut: [NotDeletedFile],
        continuation: AsyncStream<DeleteEvent>.Continuation
    ) {
        let outcome = DeleteRules.classify(
            successful: (result[.successful] ?? []).compactMap { $0.name },
            canceled: (result[.canceled] ?? []).compactMap { $0.name },
            failed: (result[.failed] ?? []).compactMap { $0.name },
            requested: deleteRequestedNames,
            failReasons: deleteFailReasons,
            errorDescription: error.map { ($0 as NSError).localizedDescription },
            checkedOut: checkedOut
        )
        finishDelete(continuation: continuation, deleted: outcome.deleted, notDeleted: outcome.notDeleted)
    }


    /// Close-out (Q32): counts go to the model, the phone counts refresh
    /// the left panel, the stream closes. Late didRemove messages drop
    /// harmlessly after the finish.
    private func finishDelete(
        continuation: AsyncStream<DeleteEvent>.Continuation,
        deleted: [String],
        notDeleted: [NotDeletedFile]
    ) {
        publishSnapshot()
        continuation.yield(.finished(deleted: deleted, notDeleted: notDeleted))
        continuation.finish()
        deleteStream = nil
        pendingDeleteNames = []
        deleteRemovedCount = 0
    }

    /// Short per-photo reason text (ICDeleteError → screen wording).
    /// (non-frozen @objc enum — forward-compat unknown case gets a
    /// neutral text)
    private static func deleteReasonText(_ reason: ICDeleteError) -> String {
        switch reason {
        case .fileMissing: return "the photo is no longer on the phone"
        case .readOnly: return "the phone refused: read-only"
        case .deviceMissing: return "the phone disconnected"
        case .canceled: return "the deletion was canceled"
            default: return "the phone refused the deletion"
        }
    }
}

// MARK: - ICDeviceBrowserDelegate (required: didAdd / didRemove)

extension DeviceSource: @preconcurrency ICDeviceBrowserDelegate {
    func deviceBrowser(_ browser: ICDeviceBrowser, didAdd device: ICDevice, moreComing: Bool) {
        Self.onMain { self.cameraAdded(device) }
    }

    func deviceBrowser(_ browser: ICDeviceBrowser, didRemove device: ICDevice, moreGoing: Bool) {
        Self.onMain { self.cameraRemoved(device) }
    }
}

// MARK: - ICCameraDeviceDelegate (inherits ICDeviceDelegate's required trio)

extension DeviceSource: @preconcurrency ICCameraDeviceDelegate {
    func device(_ device: ICDevice, didOpenSessionWithError error: (any Error)?) {
        // Open result — the phone-side allow/deny is the user's business; if
        // denied, the device shows named-but-unenumerated, which is honest.
        // ICC returns -9943 "Please unlock <name>" here while the phone is
        // locked (the cached catalog still arrives; downloads need the
        // unlocked state) — surfaced for Step 1's Locked state.
        Self.onMain {
            self.sessionLocked = Self.isPhoneLockedError(error)
            self.sessionOpenFailed = error != nil && !self.sessionLocked
            self.clearRefresh() // the open result ends a pending Refresh
            if self.sessionLocked {
                self.scheduleLockRetry()
            } else {
                self.lockRetryTimer?.invalidate()
                self.lockRetryTimer = nil
            }
            self.publishSnapshot()
        }
    }

    func device(_ device: ICDevice, didCloseSessionWithError error: (any Error)?) {
        Self.onMain {}
    }

    func didRemove(_ device: ICDevice) {
        Self.onMain { self.cameraRemoved(device) }
    }

    func cameraDevice(_ camera: ICCameraDevice, didAdd items: [ICCameraItem]) {
        Self.onMain { self.publishSnapshot() }
    }

    func cameraDevice(_ camera: ICCameraDevice, didRemove items: [ICCameraItem]) {
        Self.onMain {
            self.recordRemovedItems(items) // IC deletion ticks (Q32), then the catalog refresh
            self.publishSnapshot()
        }
    }

    /// One request file left the phone → one progress tick. The pending-
    /// names filter keeps foreign catalog removals out of the count; M7.1
    /// showed exactly one didRemove per file (no double-fire observed).
    private func recordRemovedItems(_ items: [ICCameraItem]) {
        guard !pendingDeleteNames.isEmpty else { return }
        var advanced = false
        for item in items {
            guard let name = item.name, pendingDeleteNames.contains(name) else { continue }
            deleteRemovedCount += 1
            advanced = true
        }
        if advanced, let continuation = deleteStream {
            continuation.yield(.progress(
                done: deleteRemovedCount,
                total: deleteRequestedTotal
            ))
        }
    }

    func deviceDidBecomeReady(withCompleteContentCatalog device: ICCameraDevice) {
        Self.onMain {
            self.catalogReady = true
            self.clearRefresh() // the catalog finished; nothing left to wait for
            self.publishSnapshot() // final read after all batches
        }
    }

    // Required by the protocol; the discovery slice has nothing for them.
    func cameraDevice(_ camera: ICCameraDevice, didReceiveThumbnail thumbnail: CGImage?, for item: ICCameraItem, error: (any Error)?) {}
    func cameraDevice(_ camera: ICCameraDevice, didReceiveMetadata metadata: [AnyHashable: Any]?, for item: ICCameraItem, error: (any Error)?) {}
    func cameraDevice(_ camera: ICCameraDevice, didRenameItems items: [ICCameraItem]) {}
    func cameraDeviceDidChangeCapability(_ camera: ICCameraDevice) {}
    func cameraDevice(_ camera: ICCameraDevice, didReceivePTPEvent eventData: Data) {}
    // M4.5: restriction events carry the launch-time locked phone. Enable:
    // Apple device pass-code-locked, media unavailable. Remove: unlocked and
    // available again — the unlock lands green with no click.
    func cameraDeviceDidEnableAccessRestriction(_ device: ICDevice) {
        Self.onMain {
            guard device === self.camera else { return }
            self.sessionLocked = true
            self.publishSnapshot()
        }
    }

    func cameraDeviceDidRemoveAccessRestriction(_ device: ICDevice) {
        Self.onMain {
            guard device === self.camera else { return }
            self.sessionLocked = false
            self.lockRetryTimer?.invalidate()
            self.lockRetryTimer = nil
            self.publishSnapshot()
        }
    }

}

// MARK: - Download types (IC2)

/// Failures that abort a device download run into the wizard's catch.
enum DeviceDownloadError: Error {
    /// No ICCameraDevice with an open session at export time.
    case cameraUnavailable
    /// ICC -9943: the phone is locked (or the phone-side prompt was denied).
    case phoneLocked
}

private struct DownloadResult {
    let saved: String?
    let error: Error?
}

// MARK: - Deletion event (IC3; the value types live in OffloadKit)

/// Deletion events — same stream shape as the copy (Q32).
enum DeleteEvent {
    /// The request starts; total counts only the photos that passed Q28.
    case started(total: Int)
    /// One request file left the phone (delegate didRemove).
    case progress(done: Int, total: Int)
    /// The request completion — the authority for the end (Q32).
    case finished(deleted: [String], notDeleted: [NotDeletedFile])
    /// Nothing started: no open session / unreadable file list.
    case failed(reason: String)
}
