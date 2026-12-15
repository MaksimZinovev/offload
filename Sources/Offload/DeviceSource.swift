import Foundation
import ImageCaptureCore
import PhotosExportCore
import UniformTypeIdentifiers

/// One device seen through the ImageCaptureCore browser — the wizard's
/// real-mode truth (IC1). Photo/video split falls out of item UTIs for free;
/// stats we cannot derive (GB size, year range) are not here at all.
struct DeviceSnapshot {
    var connected = false
    /// Session open failed with ICC -9943 — the phone is locked (Step 1's
    /// yellow-dot state); false in the demo's empty snapshot.
    var locked = false
    var deviceName: String?
    /// Media files on the camera (`camera.mediaFiles`: image, movie, audio;
    /// folders excluded). 0 while the session opens / enumerates — nothing is
    /// fabricated meanwhile; the completed-catalog signal is the final word.
    var itemCount = 0
    var photoCount = 0
    var videoCount = 0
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

    private enum ItemKind { case photo, video, other }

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
        snapshot = DeviceSnapshot()
    }

    // MARK: - Main-actor handlers (delegate bridge targets)

    /// Step 1 "Refresh" (M4.5-b): a present camera re-opens its session in
    /// place — never the lossy browser restart; restart is for scanning
    /// anew when no camera is present (the launch path).
    func refresh() {
        if let camera {
            camera.requestOpenSession()
        } else {
            stop()
            start()
        }
    }

    private func cameraAdded(_ device: ICDevice) {
        guard camera == nil, let camera = device as? ICCameraDevice else { return }
        self.camera = camera
        camera.delegate = self
        camera.requestOpenSession()
        publishSnapshot()
    }

    private func cameraRemoved(_ device: ICDevice) {
        guard camera != nil, device === camera else { return }
        camera = nil
        sessionLocked = false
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

    private static func itemKind(_ item: ICCameraItem) -> ItemKind {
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
        if let camera {
            snap.deviceName = camera.name ?? camera.productKind ?? "iPhone"
            // One walk per publish; publishes are batch-boundary events, so
            // this stays at batch cost even for the full 2,425-item catalog.
            let mediaFiles = camera.mediaFiles ?? []
            snap.itemCount = mediaFiles.count
            for item in mediaFiles {
                switch Self.itemKind(item) {
                case .photo: snap.photoCount += 1
                case .video: snap.videoCount += 1
                case .other: break
                }
            }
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
        let calendar = Calendar.current
        var preparedItems: [(file: ICCameraFile, isVideo: Bool, date: Date, directory: URL)] = []
        for item in mediaFiles {
            guard let file = item as? ICCameraFile,
                  let date = file.creationDate,
                  let year = calendar.dateComponents([.year, .month], from: date).year,
                  let month = calendar.dateComponents([.year, .month], from: date).month
            else { continue }
            let isVideo: Bool
            switch Self.itemKind(item) {
            case .photo: isVideo = false
            case .video: isVideo = true
            case .other: continue // audio/sidecars: not this product's media
            }
            let directory = target
                .appendingPathComponent(String(year))
                .appendingPathComponent(String(format: "%02d", month))
            preparedItems.append((file, isVideo, date, directory))
        }
        switch selection {
        case .latest(let count):
            // Real device semantics: the 10 most recent by capture date (this
            // supersedes the .currentYear approximation for the device path;
            // the engine's file-source path keeps .currentYear).
            preparedItems.sort { $0.date > $1.date }
            preparedItems = Array(preparedItems.prefix(count))
        case .years(let years):
            preparedItems = preparedItems.filter { years.contains(calendar.component(.year, from: $0.date)) }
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
            if let name = prepared.file.name, !name.isEmpty,
               FileManager.default.fileExists(atPath: prepared.directory.appendingPathComponent(name).path) {
                exportedCount += 1
                // Skip-existing (M5.1) still means "the copy is on disk" —
                // it joins the delete candidate list (IC3).
                let url = prepared.directory.appendingPathComponent(name)
                copiedFiles.append(CopiedFile(phoneName: name, folderURL: url, folderSize: Self.fileSize(at: url)))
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
                    folderSize: Self.fileSize(at: url)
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

    /// Live-catalog count for a screen-5 selection — the estimator-side
    /// mirror of the IC2 download prep (same walk: photo/video media only,
    /// missing creation date skipped, never crash). Pull-style: the model
    /// calls this on need (a ~2.4K-item walk is bounded; no new publishes).
    /// Catalog 0/incomplete shows the live count as-is — never a placeholder.
    func selectionCount(for selection: DeviceSelection) -> Int {
        guard let camera, camera.hasOpenSession, let mediaFiles = camera.mediaFiles else { return 0 }
        let calendar = Calendar.current
        var eligibleDates: [Date] = []
        for item in mediaFiles {
            guard let file = item as? ICCameraFile, let date = file.creationDate,
                  Self.itemKind(item) != .other else { continue }
            eligibleDates.append(date)
        }
        switch selection {
        case .latest(let count):
            // N most recent by capture date → min(N, eligible).
            return min(count, eligibleDates.count)
        case .years(let years):
            let yearSet = Set(years)
            return eligibleDates.filter { yearSet.contains(calendar.component(.year, from: $0)) }.count
        }
    }

    /// ICC callbacks arrive off-main; all state above is main-actor.
    private nonisolated static func onMain(_ body: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated(body)
        } else {
            Task { @MainActor in body() }
        }
    }

    /// Byte size on disk; 0 when the file vanished mid-run (honest: the Q28
    /// delete check reads fresh attributes anyway at delete time).
    private static func fileSize(at url: URL) -> Int {
        let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
        return (attrs?[.size] as? UInt64).map(Int.init) ?? 0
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
        for item in mediaFiles {
            if let file = item as? ICCameraFile {
                byName[file.name ?? "", default: []].append(file)
            }
        }
        var verified: [ICCameraFile] = []
        var checkedOut: [NotDeletedFile] = []
        for photo in copied {
            let matches = byName[photo.phoneName] ?? []
            guard matches.count == 1, let phoneFile = matches.first else {
                checkedOut.append(NotDeletedFile(name: photo.phoneName, reason: "not found on the phone"))
                continue
            }
            if Int(phoneFile.fileSize) == Self.fileSize(at: photo.folderURL) {
                verified.append(phoneFile)
            } else {
                checkedOut.append(NotDeletedFile(name: photo.phoneName, reason: "the copy is not complete"))
            }
        }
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
        let deleted = (result[.successful] ?? []).compactMap { $0.name }
        var reasons = deleteFailReasons
        for item in result[.canceled] ?? [] {
            if let name = item.name { reasons[name] = "the deletion was canceled" }
        }
        for item in result[.failed] ?? [] {
            if let name = item.name { reasons[name] = reasons[name] ?? "the phone refused the deletion" }
        }
        let deletedNames = Set(deleted)
        var notDeleted = checkedOut
        for name in deleteRequestedNames where !deletedNames.contains(name) {
            notDeleted.append(NotDeletedFile(
                name: name,
                reason: reasons[name]
                    ?? error.map { ($0 as NSError).localizedDescription }
                    ?? "the phone refused the deletion"
            ))
        }
        finishDelete(continuation: continuation, deleted: deleted, notDeleted: notDeleted)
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
        case .fileMissing: return "the file is no longer on the phone"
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
        Self.onMain { self.publishSnapshot() } // final read after all batches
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

/// Screen-5 selection in real device semantics (see DeviceSource.download).
enum DeviceSelection {
    case latest(Int)
    case years([Int])
}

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

// MARK: - Deletion types (IC3; no ImageCaptureCore types in the value type)

/// One photo this run copied — the delete candidate (Q28's pair: phone
/// name ↔ folder file). A value type; it carries no device references —
/// the Q32 check deliberately re-finds the phone file at delete time.
struct CopiedFile {
    /// The exact file name on the phone.
    let phoneName: String
    /// Where the copy lives in the destination year/month folder.
    let folderURL: URL
    /// The folder file's byte size when the copy ended.
    let folderSize: Int
}

/// A photo that was not deleted, with the short reason (Q32: each non-
/// deleted photo reports a reason).
struct NotDeletedFile {
    let name: String
    let reason: String
}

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