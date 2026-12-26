import Foundation
import OffloadKit

/// `--selftest`: the delete and selection rules against real files on disk
/// (fresh byte sizes) in a fresh temp folder. Prints one line per check and
/// returns 0 when all pass, 1 otherwise. No device, no window, no network.
enum SelfTest {
    @MainActor
    static func run() -> Int32 {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("offload-selftest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        var passed = 0
        var failed = 0
        func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
            if ok {
                passed += 1
                print("selftest PASS \(name)")
            } else {
                failed += 1
                print("selftest FAIL \(name): \(detail())")
            }
        }
        func write(_ name: String, bytes: Int, in folder: URL) -> URL {
            let url = folder.appendingPathComponent(name)
            try? Data(count: bytes).write(to: url)
            return url
        }

        let date = calendar.date(from: DateComponents(year: 2026, month: 3, day: 5, hour: 12))!
        let folder = SelectionRules.folderURL(target: root, date: date, calendar: calendar)
        check(
            "folder-url",
            folder?.path == root.appendingPathComponent("2026/03").path,
            "got \(folder?.path ?? "nil")"
        )
        let dir = folder ?? root.appendingPathComponent("2026/03")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let match = write("match.jpg", bytes: 12, in: dir)
        let mismatch = write("mismatch.jpg", bytes: 10, in: dir)
        let ghost = write("ghost.jpg", bytes: 12, in: dir)
        let duplicate = write("duplicate.jpg", bytes: 12, in: dir)
        let stale = write("stale.jpg", bytes: 12, in: dir)
        let missing = dir.appendingPathComponent("missing.jpg") // never written

        let phone: [CatalogItem] = [
            CatalogItem(name: "match.jpg", phoneSize: 12),
            CatalogItem(name: "mismatch.jpg", phoneSize: 12),
            CatalogItem(name: "missing.jpg", phoneSize: 12),
            CatalogItem(name: "duplicate.jpg", phoneSize: 12),
            CatalogItem(name: "duplicate.jpg", phoneSize: 12),
            CatalogItem(name: "stale.jpg", phoneSize: 12)
        ]

        let matchResult = DeleteRules.verify(
            copied: [CopiedFile(phoneName: "match.jpg", folderURL: match, folderSize: 12)],
            phoneFiles: phone
        )
        check(
            "verify-match",
            matchResult.verified == ["match.jpg"] && matchResult.notDeleted.isEmpty,
            "verified=\(matchResult.verified) notDeleted=\(matchResult.notDeleted)"
        )

        let mismatchResult = DeleteRules.verify(
            copied: [CopiedFile(phoneName: "mismatch.jpg", folderURL: mismatch, folderSize: 10)],
            phoneFiles: phone
        )
        check(
            "verify-mismatch-blocked",
            mismatchResult.verified.isEmpty && mismatchResult.notDeleted == [
                NotDeletedFile(name: "mismatch.jpg", reason: "the copy is not complete")
            ],
            "verified=\(mismatchResult.verified) notDeleted=\(mismatchResult.notDeleted)"
        )

        let missingResult = DeleteRules.verify(
            copied: [CopiedFile(phoneName: "missing.jpg", folderURL: missing, folderSize: 12)],
            phoneFiles: phone
        )
        check(
            "verify-missing-blocked",
            missingResult.verified.isEmpty && missingResult.notDeleted == [
                NotDeletedFile(name: "missing.jpg", reason: "the copy is not complete")
            ],
            "verified=\(missingResult.verified) notDeleted=\(missingResult.notDeleted)"
        )

        let ghostResult = DeleteRules.verify(
            copied: [CopiedFile(phoneName: "ghost.jpg", folderURL: ghost, folderSize: 12)],
            phoneFiles: phone
        )
        check(
            "verify-not-on-phone",
            ghostResult.verified.isEmpty && ghostResult.notDeleted == [
                NotDeletedFile(name: "ghost.jpg", reason: "not found on the phone")
            ],
            "verified=\(ghostResult.verified) notDeleted=\(ghostResult.notDeleted)"
        )

        let duplicateResult = DeleteRules.verify(
            copied: [CopiedFile(phoneName: "duplicate.jpg", folderURL: duplicate, folderSize: 12)],
            phoneFiles: phone
        )
        check(
            "verify-duplicate-blocked",
            duplicateResult.verified.isEmpty && duplicateResult.notDeleted == [
                NotDeletedFile(name: "duplicate.jpg", reason: "not found on the phone")
            ],
            "verified=\(duplicateResult.verified) notDeleted=\(duplicateResult.notDeleted)"
        )

        let mixedResult = DeleteRules.verify(
            copied: [
                CopiedFile(phoneName: "match.jpg", folderURL: match, folderSize: 12),
                CopiedFile(phoneName: "mismatch.jpg", folderURL: mismatch, folderSize: 10),
                CopiedFile(phoneName: "ghost.jpg", folderURL: ghost, folderSize: 12)
            ],
            phoneFiles: phone
        )
        check(
            "verify-mixed-batch",
            mixedResult.verified == ["match.jpg"] && mixedResult.notDeleted == [
                NotDeletedFile(name: "mismatch.jpg", reason: "the copy is not complete"),
                NotDeletedFile(name: "ghost.jpg", reason: "not found on the phone")
            ],
            "verified=\(mixedResult.verified) notDeleted=\(mixedResult.notDeleted)"
        )

        let staleResult = DeleteRules.verify(
            copied: [CopiedFile(phoneName: "stale.jpg", folderURL: stale, folderSize: 999)],
            phoneFiles: phone
        )
        check(
            "verify-fresh-size",
            staleResult.verified == ["stale.jpg"] && staleResult.notDeleted.isEmpty,
            "verified=\(staleResult.verified) notDeleted=\(staleResult.notDeleted)"
        )

        let emptyResult = DeleteRules.verify(copied: [], phoneFiles: phone)
        check(
            "verify-empty",
            emptyResult.verified.isEmpty && emptyResult.notDeleted.isEmpty,
            "verified=\(emptyResult.verified) notDeleted=\(emptyResult.notDeleted)"
        )

        check(
            "skip-existing",
            SelectionRules.isAlreadyCopied(name: "match.jpg", in: dir)
                && !SelectionRules.isAlreadyCopied(name: "absent.jpg", in: dir),
            "existing or missing file got the wrong answer"
        )

        let displayedDefault = WizardModel.displayPath(WizardModel.defaultDestination)
        check(
            "display-default-path",
            displayedDefault == "~/Pictures/Offload",
            "got \(displayedDefault)"
        )

        let outcome = DeleteRules.classify(
            successful: ["match.jpg"],
            canceled: ["canceled.jpg"],
            failed: ["refused.jpg"],
            requested: ["match.jpg", "canceled.jpg", "refused.jpg", "leftover.jpg"],
            failReasons: [:],
            errorDescription: "the phone is gone",
            checkedOut: []
        )
        check(
            "classify-result",
            outcome.deleted == ["match.jpg"] && outcome.notDeleted == [
                NotDeletedFile(name: "canceled.jpg", reason: "the deletion was canceled"),
                NotDeletedFile(name: "refused.jpg", reason: "the phone refused the deletion"),
                NotDeletedFile(name: "leftover.jpg", reason: "the phone is gone")
            ],
            "deleted=\(outcome.deleted) notDeleted=\(outcome.notDeleted)"
        )

        let precedence = DeleteRules.classify(
            successful: [],
            canceled: ["b.jpg"],
            failed: ["a.jpg"],
            requested: ["a.jpg", "b.jpg"],
            failReasons: [
                "a.jpg": "the phone refused: read-only",
                "b.jpg": "the photo is no longer on the phone"
            ],
            errorDescription: nil,
            checkedOut: [NotDeletedFile(name: "checked.jpg", reason: "the copy is not complete")]
        )
        check(
            "classify-precedence",
            precedence.notDeleted == [
                NotDeletedFile(name: "checked.jpg", reason: "the copy is not complete"),
                NotDeletedFile(name: "a.jpg", reason: "the phone refused: read-only"),
                NotDeletedFile(name: "b.jpg", reason: "the deletion was canceled")
            ],
            "notDeleted=\(precedence.notDeleted)"
        )

        print("selftest: \(passed) passed, \(failed) failed")
        return failed == 0 ? 0 : 1
    }
}
