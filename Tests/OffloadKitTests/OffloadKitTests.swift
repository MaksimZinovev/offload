import Foundation
import OffloadKit
import Testing

// Fixed calendar/timezone so the year/month rules never depend on the
// machine's clock settings.
private var utcCalendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}

private func utcDate(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
    utcCalendar.date(from: DateComponents(
        year: year, month: month, day: day, hour: hour, minute: 0, second: 0
    ))!
}

private func makeTempFolder() throws -> URL {
    let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
}

private func writeFile(_ url: URL, bytes: Int) throws {
    try Data(count: bytes).write(to: url)
}

// MARK: - Delete verification (Q28)

@Test func verifyPassesWhenFolderBytesEqualPhoneSize() throws {
    let folder = try makeTempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let url = folder.appendingPathComponent("IMG_0001.JPG")
    try writeFile(url, bytes: 12)

    let result = DeleteRules.verify(
        copied: [CopiedFile(phoneName: "IMG_0001.JPG", folderURL: url, folderSize: 12)],
        phoneFiles: [CatalogItem(name: "IMG_0001.JPG", phoneSize: 12)]
    )

    #expect(result.verified == ["IMG_0001.JPG"])
    #expect(result.notDeleted.isEmpty)
}

@Test func verifyBlocksSizeMismatch() throws {
    let folder = try makeTempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let url = folder.appendingPathComponent("IMG_0001.JPG")
    try writeFile(url, bytes: 10)

    let result = DeleteRules.verify(
        copied: [CopiedFile(phoneName: "IMG_0001.JPG", folderURL: url, folderSize: 10)],
        phoneFiles: [CatalogItem(name: "IMG_0001.JPG", phoneSize: 12)]
    )

    #expect(result.verified.isEmpty)
    #expect(result.notDeleted == [
        NotDeletedFile(name: "IMG_0001.JPG", reason: "the copy is not complete")
    ])
}

@Test func verifyBlocksMissingFolderFile() throws {
    let folder = try makeTempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    // The file is absent: the fresh disk size reads 0, which differs from
    // the phone file's bytes.
    let url = folder.appendingPathComponent("IMG_0001.JPG")

    let result = DeleteRules.verify(
        copied: [CopiedFile(phoneName: "IMG_0001.JPG", folderURL: url, folderSize: 12)],
        phoneFiles: [CatalogItem(name: "IMG_0001.JPG", phoneSize: 12)]
    )

    #expect(result.verified.isEmpty)
    #expect(result.notDeleted == [
        NotDeletedFile(name: "IMG_0001.JPG", reason: "the copy is not complete")
    ])
}

@Test func verifyBlocksNameMissingOnPhone() throws {
    let folder = try makeTempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let url = folder.appendingPathComponent("IMG_0002.JPG")
    try writeFile(url, bytes: 12)

    let result = DeleteRules.verify(
        copied: [CopiedFile(phoneName: "IMG_0002.JPG", folderURL: url, folderSize: 12)],
        phoneFiles: [CatalogItem(name: "IMG_0001.JPG", phoneSize: 12)]
    )

    #expect(result.verified.isEmpty)
    #expect(result.notDeleted == [
        NotDeletedFile(name: "IMG_0002.JPG", reason: "not found on the phone")
    ])
}

@Test func verifyBlocksDuplicateNameOnPhone() throws {
    let folder = try makeTempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let url = folder.appendingPathComponent("IMG_0001.JPG")
    try writeFile(url, bytes: 12)

    let result = DeleteRules.verify(
        copied: [CopiedFile(phoneName: "IMG_0001.JPG", folderURL: url, folderSize: 12)],
        phoneFiles: [
            CatalogItem(name: "IMG_0001.JPG", phoneSize: 12),
            CatalogItem(name: "IMG_0001.JPG", phoneSize: 12)
        ]
    )

    #expect(result.verified.isEmpty)
    #expect(result.notDeleted == [
        NotDeletedFile(name: "IMG_0001.JPG", reason: "not found on the phone")
    ])
}

@Test func verifyMixedBatchKeepsCopiedOrder() throws {
    let folder = try makeTempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }

    let good = folder.appendingPathComponent("good.jpg")
    let mismatch = folder.appendingPathComponent("mismatch.jpg")
    let absent = folder.appendingPathComponent("absent.jpg")
    let duplicate = folder.appendingPathComponent("duplicate.jpg")
    try writeFile(good, bytes: 12)
    try writeFile(mismatch, bytes: 10)
    try writeFile(duplicate, bytes: 12)

    let copied = [
        CopiedFile(phoneName: "good.jpg", folderURL: good, folderSize: 12),
        CopiedFile(phoneName: "mismatch.jpg", folderURL: mismatch, folderSize: 10),
        CopiedFile(phoneName: "absent.jpg", folderURL: absent, folderSize: 12),
        CopiedFile(phoneName: "duplicate.jpg", folderURL: duplicate, folderSize: 12)
    ]
    let phone = [
        CatalogItem(name: "good.jpg", phoneSize: 12),
        CatalogItem(name: "mismatch.jpg", phoneSize: 12),
        CatalogItem(name: "duplicate.jpg", phoneSize: 12),
        CatalogItem(name: "duplicate.jpg", phoneSize: 12)
    ]

    let result = DeleteRules.verify(copied: copied, phoneFiles: phone)

    #expect(result.verified == ["good.jpg"])
    #expect(result.notDeleted == [
        NotDeletedFile(name: "mismatch.jpg", reason: "the copy is not complete"),
        NotDeletedFile(name: "absent.jpg", reason: "not found on the phone"),
        NotDeletedFile(name: "duplicate.jpg", reason: "not found on the phone")
    ])
}

@Test func verifyReadsFreshFolderSizeNotCopiedSize() throws {
    let folder = try makeTempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let url = folder.appendingPathComponent("IMG_0001.JPG")
    // The copy was recorded as 5 bytes, but the file on disk now matches the
    // phone's 12 bytes: the fresh read decides.
    try writeFile(url, bytes: 12)

    let result = DeleteRules.verify(
        copied: [CopiedFile(phoneName: "IMG_0001.JPG", folderURL: url, folderSize: 5)],
        phoneFiles: [CatalogItem(name: "IMG_0001.JPG", phoneSize: 12)]
    )

    #expect(result.verified == ["IMG_0001.JPG"])
    #expect(result.notDeleted.isEmpty)
}

@Test func verifyEmptyCopiedListDoesNothing() {
    let result = DeleteRules.verify(
        copied: [],
        phoneFiles: [CatalogItem(name: "IMG_0001.JPG", phoneSize: 12)]
    )

    #expect(result.verified.isEmpty)
    #expect(result.notDeleted.isEmpty)
}

// MARK: - Delete result classification (Q32)

@Test func classifySuccessfulAndLeftoverReasonPrecedence() {
    // "a" succeeds; "b" has a failReason; "c" and "d" have none and fall
    // back to the completion error (failReason wins over errorDescription).
    let outcome = DeleteRules.classify(
        successful: ["a"],
        canceled: [],
        failed: [],
        requested: ["a", "b", "c", "d"],
        failReasons: ["b": "the phone refused: read-only"],
        errorDescription: "the deletion failed",
        checkedOut: []
    )

    #expect(outcome.deleted == ["a"])
    #expect(outcome.notDeleted == [
        NotDeletedFile(name: "b", reason: "the phone refused: read-only"),
        NotDeletedFile(name: "c", reason: "the deletion failed"),
        NotDeletedFile(name: "d", reason: "the deletion failed")
    ])
}

@Test func classifyCanceledAndFailedReasons() {
    // Canceled overrides a failReason; failed keeps an existing failReason
    // and otherwise gets the default refusal text.
    let outcome = DeleteRules.classify(
        successful: [],
        canceled: ["b"],
        failed: ["a", "d"],
        requested: ["a", "b", "d"],
        failReasons: ["a": "the phone refused: read-only", "b": "the photo is no longer on the phone"],
        errorDescription: "the deletion failed",
        checkedOut: []
    )

    #expect(outcome.deleted.isEmpty)
    #expect(outcome.notDeleted == [
        NotDeletedFile(name: "a", reason: "the phone refused: read-only"),
        NotDeletedFile(name: "b", reason: "the deletion was canceled"),
        NotDeletedFile(name: "d", reason: "the phone refused the deletion")
    ])
}

@Test func classifyFallbackWithoutErrorDescription() {
    let outcome = DeleteRules.classify(
        successful: [],
        canceled: [],
        failed: [],
        requested: ["a"],
        failReasons: [:],
        errorDescription: nil,
        checkedOut: []
    )

    #expect(outcome.notDeleted == [
        NotDeletedFile(name: "a", reason: "the phone refused the deletion")
    ])
}

@Test func classifyKeepsCheckedOutFirstThenLeftoversInRequestedOrder() {
    let outcome = DeleteRules.classify(
        successful: ["b"],
        canceled: [],
        failed: [],
        requested: ["a", "b", "c", "d"],
        failReasons: [:],
        errorDescription: nil,
        checkedOut: [NotDeletedFile(name: "checked.jpg", reason: "the copy is not complete")]
    )

    #expect(outcome.deleted == ["b"])
    #expect(outcome.notDeleted == [
        NotDeletedFile(name: "checked.jpg", reason: "the copy is not complete"),
        NotDeletedFile(name: "a", reason: "the phone refused the deletion"),
        NotDeletedFile(name: "c", reason: "the phone refused the deletion"),
        NotDeletedFile(name: "d", reason: "the phone refused the deletion")
    ])
}

// MARK: - Skip-existing (M5.1)

@Test func alreadyCopiedFindsSameNameFile() throws {
    let folder = try makeTempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    try writeFile(folder.appendingPathComponent("IMG_0001.JPG"), bytes: 1)

    #expect(SelectionRules.isAlreadyCopied(name: "IMG_0001.JPG", in: folder))
    #expect(!SelectionRules.isAlreadyCopied(name: "IMG_0002.JPG", in: folder))
    #expect(!SelectionRules.isAlreadyCopied(name: "", in: folder))
}

// MARK: - Selection

@Test func latestPicksNewestByCreationDateInDescendingOrder() {
    let items = [
        CatalogItem(name: "p1", kind: .photo, creationDate: utcDate(2026, 3, 5)),
        CatalogItem(name: "v1", kind: .video, creationDate: utcDate(2026, 3, 10)),
        CatalogItem(name: "other", kind: .other, creationDate: utcDate(2026, 3, 11)),
        CatalogItem(name: "undated", kind: .photo, creationDate: nil),
        CatalogItem(name: "p2", kind: .photo, creationDate: utcDate(2025, 12, 31)),
        CatalogItem(name: "v2", kind: .video, creationDate: utcDate(2026, 1, 2))
    ]

    #expect(
        SelectionRules.selectedIndices(of: items, selection: .latest(2), calendar: utcCalendar)
            == [1, 0]
    )
    // Fewer than N returns all eligible (photo/video with a date), newest first.
    #expect(
        SelectionRules.selectedIndices(of: items, selection: .latest(10), calendar: utcCalendar)
            == [1, 0, 5, 4]
    )
    #expect(
        SelectionRules.selectedIndices(of: items, selection: .latest(0), calendar: utcCalendar)
            == []
    )
}

@Test func yearsFiltersByCaptureYearInWalkOrder() {
    let items = [
        CatalogItem(name: "p1", kind: .photo, creationDate: utcDate(2026, 3, 5)),
        CatalogItem(name: "v1", kind: .video, creationDate: utcDate(2026, 3, 10)),
        CatalogItem(name: "other", kind: .other, creationDate: utcDate(2026, 3, 11)),
        CatalogItem(name: "undated", kind: .photo, creationDate: nil),
        CatalogItem(name: "p2", kind: .photo, creationDate: utcDate(2025, 12, 31)),
        CatalogItem(name: "v2", kind: .video, creationDate: utcDate(2026, 1, 2))
    ]

    #expect(
        SelectionRules.selectedIndices(of: items, selection: .years([2026]), calendar: utcCalendar)
            == [0, 1, 5]
    )
    #expect(
        SelectionRules.selectedIndices(of: items, selection: .years([2025]), calendar: utcCalendar)
            == [4]
    )
    #expect(
        SelectionRules.selectedIndices(of: items, selection: .years([2025, 2026]), calendar: utcCalendar)
            == [0, 1, 4, 5]
    )
    #expect(
        SelectionRules.selectedIndices(of: items, selection: .years([2030]), calendar: utcCalendar)
            == []
    )
}

// MARK: - Folder URL

@Test func folderURLIsYearAndZeroPaddedMonth() {
    let target = URL(fileURLWithPath: "/tmp/offload-out")

    #expect(
        SelectionRules.folderURL(target: target, date: utcDate(2026, 3, 5), calendar: utcCalendar)?.path
            == "/tmp/offload-out/2026/03"
    )
    #expect(
        SelectionRules.folderURL(target: target, date: utcDate(2026, 11, 20), calendar: utcCalendar)?.path
            == "/tmp/offload-out/2026/11"
    )
    #expect(
        SelectionRules.folderURL(target: target, date: utcDate(2025, 1, 1), calendar: utcCalendar)?.path
            == "/tmp/offload-out/2025/01"
    )
}

// MARK: - Device facts

@Test func deviceFactsSumSizesAndIgnoreNegativeValues() {
    #expect(DeviceFacts.totalBytes([12, 0, 20]) == 32)
    #expect(DeviceFacts.totalBytes([-4, 5]) == 5)
    #expect(DeviceFacts.totalBytes([]) == 0)
}

@Test func deviceFactsYearRangeHandlesEmptyAndSingleYear() {
    let dates = [utcDate(2024, 5, 1), utcDate(2019, 12, 31), utcDate(2026, 1, 2)]
    #expect(DeviceFacts.yearRange(dates, calendar: utcCalendar) == 2019...2026)
    #expect(DeviceFacts.yearRange([], calendar: utcCalendar) == nil)
    #expect(DeviceFacts.yearRange([utcDate(2026, 1, 2)], calendar: utcCalendar) == 2026...2026)
}
