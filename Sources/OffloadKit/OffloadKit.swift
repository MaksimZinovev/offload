import Foundation

// MARK: - Selection (Step 4 copy prep, Step 2 estimate)

/// The media kinds the device path keeps; audio and sidecars are dropped.
public enum MediaKind {
    case photo
    case video
    case other
}

/// One phone file, as the pure rules see it (name, kind, capture date,
/// byte size on the phone).
public struct CatalogItem {
    public let name: String
    public let kind: MediaKind
    public let creationDate: Date?
    public let phoneSize: Int

    public init(
        name: String,
        kind: MediaKind = .other,
        creationDate: Date? = nil,
        phoneSize: Int = 0
    ) {
        self.name = name
        self.kind = kind
        self.creationDate = creationDate
        self.phoneSize = phoneSize
    }
}

/// Screen-5 selection in real device semantics (see DeviceSource.download).
public enum DeviceSelection {
    case latest(Int)
    case years([Int])
}

/// Pure selection rules: which phone items a selection picks and where a
/// capture date lands in the destination.
public enum SelectionRules {
    /// Indices into `items` for the picked items: photo/video with a capture
    /// date only (missing date skipped, never crashed); `.latest` sorts by
    /// capture date descending and keeps the first count; `.years` keeps the
    /// walk order and filters by capture year.
    public static func selectedIndices(
        of items: [CatalogItem],
        selection: DeviceSelection,
        calendar: Calendar = .current
    ) -> [Int] {
        var eligible: [(index: Int, date: Date)] = []
        for (index, item) in items.enumerated() {
            guard item.kind != .other, let date = item.creationDate else { continue }
            eligible.append((index, date))
        }
        switch selection {
        case .latest(let count):
            return eligible.sorted { $0.date > $1.date }.prefix(count).map(\.index)
        case .years(let years):
            let yearSet = Set(years)
            return eligible
                .filter { yearSet.contains(calendar.component(.year, from: $0.date)) }
                .map(\.index)
        }
    }

    /// `<target>/YYYY/MM` from the capture date; nil if the date has no
    /// year/month.
    public static func folderURL(target: URL, date: Date, calendar: Calendar = .current) -> URL? {
        let parts = calendar.dateComponents([.year, .month], from: date)
        guard let year = parts.year, let month = parts.month else { return nil }
        return target
            .appendingPathComponent(String(year))
            .appendingPathComponent(String(format: "%02d", month))
    }

    /// Skip-existing (M5.1): a same-name file already in the year/month
    /// folder is done — no second download.
    public static func isAlreadyCopied(name: String, in folder: URL) -> Bool {
        guard !name.isEmpty else { return false }
        return FileManager.default.fileExists(atPath: folder.appendingPathComponent(name).path)
    }
}

/// Overview facts derived from the loaded phone catalog (real-device mode).
public enum DeviceFacts {
    /// Sum of non-negative byte sizes; 0 when there are none.
    public static func totalBytes(_ sizes: [Int]) -> Int64 {
        sizes.reduce(0) { $0 + Int64(max(0, $1)) }
    }

    /// Capture-year span; nil when no dates are available.
    public static func yearRange(_ dates: [Date], calendar: Calendar = .current) -> ClosedRange<Int>? {
        let years = dates.map { calendar.component(.year, from: $0) }
        guard let low = years.min(), let high = years.max() else { return nil }
        return low...high
    }
}

// MARK: - Delete check (Q28) and result classification (Q32)

/// One photo this run copied — the delete candidate (Q28's pair: phone
/// name ↔ folder file). A value type; it carries no device references —
/// the Q32 check deliberately re-finds the phone file at delete time.
public struct CopiedFile {
    /// The exact file name on the phone.
    public let phoneName: String
    /// Where the copy lives in the destination year/month folder.
    public let folderURL: URL
    /// The folder file's byte size when the copy ended.
    public let folderSize: Int

    public init(phoneName: String, folderURL: URL, folderSize: Int) {
        self.phoneName = phoneName
        self.folderURL = folderURL
        self.folderSize = folderSize
    }
}

/// A photo that was not deleted, with the short reason (Q32: each non-
/// deleted photo reports a reason).
public struct NotDeletedFile: Equatable {
    public let name: String
    public let reason: String

    public init(name: String, reason: String) {
        self.name = name
        self.reason = reason
    }
}

/// The Q28 check result: verified phone names in the copied order, and the
/// photos that did not pass with their reasons.
public struct DeleteVerification: Equatable {
    public let verified: [String]
    public let notDeleted: [NotDeletedFile]
}

/// The Q32 completion result: deleted names in the completion order, and
/// every photo not deleted (Q28 rejections first, then the requested
/// leftovers in the order the user saw them).
public struct DeleteOutcome: Equatable {
    public let deleted: [String]
    public let notDeleted: [NotDeletedFile]
}

/// Pure delete rules: the Q28 candidate check and the Q32 result
/// classification.
public enum DeleteRules {
    /// Q28: for each copied photo, the phone file is found in the CURRENT
    /// list by exact name (exactly one match — zero or several is "not found
    /// on the phone"); then its phone byte size must equal the folder file's
    /// CURRENT byte size on disk (0 when the file is gone). Copy-time
    /// references are never reused (Q32).
    public static func verify(copied: [CopiedFile], phoneFiles: [CatalogItem]) -> DeleteVerification {
        var byName: [String: [CatalogItem]] = [:]
        for file in phoneFiles {
            byName[file.name, default: []].append(file)
        }
        var verified: [String] = []
        var notDeleted: [NotDeletedFile] = []
        for photo in copied {
            let matches = byName[photo.phoneName] ?? []
            guard matches.count == 1, let phoneFile = matches.first else {
                notDeleted.append(NotDeletedFile(name: photo.phoneName, reason: "not found on the phone"))
                continue
            }
            if phoneFile.phoneSize == FileSize.at(photo.folderURL) {
                verified.append(photo.phoneName)
            } else {
                notDeleted.append(NotDeletedFile(name: photo.phoneName, reason: "the copy is not complete"))
            }
        }
        return DeleteVerification(verified: verified, notDeleted: notDeleted)
    }

    /// The completion is the authority for the end (Q32): the per-file
    /// results decide, the deleteFailed reasons refine the texts, and the
    /// completion error (a whole-run failure) backs the leftovers.
    public static func classify(
        successful: [String],
        canceled: [String],
        failed: [String],
        requested: [String],
        failReasons: [String: String],
        errorDescription: String?,
        checkedOut: [NotDeletedFile]
    ) -> DeleteOutcome {
        var reasons = failReasons
        for name in canceled {
            reasons[name] = "the deletion was canceled"
        }
        for name in failed {
            reasons[name] = reasons[name] ?? "the phone refused the deletion"
        }
        let deletedNames = Set(successful)
        var notDeleted = checkedOut
        for name in requested where !deletedNames.contains(name) {
            notDeleted.append(NotDeletedFile(
                name: name,
                reason: reasons[name] ?? errorDescription ?? "the phone refused the deletion"
            ))
        }
        return DeleteOutcome(deleted: successful, notDeleted: notDeleted)
    }
}

/// Byte size on disk; 0 when the file vanished mid-run (honest: the Q28
/// delete check reads fresh attributes anyway at delete time).
public enum FileSize {
    public static func at(_ url: URL) -> Int {
        let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
        return (attrs?[.size] as? UInt64).map(Int.init) ?? 0
    }
}
