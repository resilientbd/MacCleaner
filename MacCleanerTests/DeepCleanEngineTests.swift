import Foundation
import Testing
@testable import MacCleaner

private struct NoopAuditLogger: AuditLogging {
    func log(_ message: String) {}
}

struct DeepCleanEngineTests {
    @Test func dryRunDoesNotDeleteFiles() async throws {
        let fileManager = FileManager.default
        let fileURL = fileManager.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).tmp")
        try Data(repeating: 0x2, count: 2048).write(to: fileURL)
        defer { try? fileManager.removeItem(at: fileURL) }

        let candidate = CleanupCandidate(
            path: fileURL.path,
            category: .temporaryFiles,
            byteSize: 2048,
            reason: "test"
        )
        let engine = DeepCleanEngine(fileManager: fileManager, logger: NoopAuditLogger())
        let results = await engine.execute(
            candidates: [candidate],
            mode: .dryRun,
            safetyPolicy: SafetyPolicy()
        )

        #expect(results.count == 1)
        #expect(results[0].wasDeleted == false)
        #expect(fileManager.fileExists(atPath: fileURL.path))
    }

    @Test func permanentDeleteRemovesFiles() async throws {
        let fileManager = FileManager.default
        let fileURL = fileManager.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).tmp")
        try Data(repeating: 0x3, count: 2048).write(to: fileURL)

        let candidate = CleanupCandidate(
            path: fileURL.path,
            category: .temporaryFiles,
            byteSize: 2048,
            reason: "test"
        )
        let engine = DeepCleanEngine(fileManager: fileManager, logger: NoopAuditLogger())
        let results = await engine.execute(
            candidates: [candidate],
            mode: .permanentDelete,
            safetyPolicy: SafetyPolicy()
        )

        #expect(results.count == 1)
        #expect(results[0].wasDeleted == true)
        #expect(fileManager.fileExists(atPath: fileURL.path) == false)
    }

    @Test func moveToTrashDeletesFromOriginalPath() async throws {
        let fileManager = FileManager.default
        let fileURL = fileManager.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).tmp")
        try Data(repeating: 0x4, count: 1024).write(to: fileURL)

        let candidate = CleanupCandidate(
            path: fileURL.path,
            category: .temporaryFiles,
            byteSize: 1024,
            reason: "trash test"
        )
        let engine = DeepCleanEngine(fileManager: fileManager, logger: NoopAuditLogger())
        let results = await engine.execute(
            candidates: [candidate],
            mode: .moveToTrash,
            safetyPolicy: SafetyPolicy()
        )

        #expect(results.count == 1)
        #expect(results[0].wasDeleted == true)
        #expect(fileManager.fileExists(atPath: fileURL.path) == false)
    }

    @Test func safetyPolicyCanBlockDeletion() async throws {
        let candidate = CleanupCandidate(
            path: "/System/test.file",
            category: .temporaryFiles,
            byteSize: 1,
            reason: "blocked test"
        )
        let engine = DeepCleanEngine(logger: NoopAuditLogger())
        let results = await engine.execute(
            candidates: [candidate],
            mode: .permanentDelete,
            safetyPolicy: SafetyPolicy()
        )

        #expect(results.count == 1)
        #expect(results[0].wasDeleted == false)
        #expect(results[0].message.contains("Blocked"))
    }
}
