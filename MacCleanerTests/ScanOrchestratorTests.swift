import Foundation
import Testing
@testable import MacCleaner

struct ScanOrchestratorTests {
    @Test func scanFindsLargeFilesInConfiguredDirectory() async throws {
        let fileManager = FileManager.default
        let root = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fileManager.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: root) }

        let fileURL = root.appendingPathComponent("large.log")
        let payload = Data(repeating: 0x1, count: 6 * 1024 * 1024)
        try payload.write(to: fileURL)

        let orchestrator = ScanOrchestrator(
            fileManager: fileManager,
            maxItemsPerDirectory: 20,
            scanTargets: [(root, .logs, "test-scan")]
        )

        let report = await orchestrator.scanCandidates(
            configuration: ScanConfiguration(mode: .full, excludedPathPrefixes: [])
        )
        #expect(report.targetStatuses.count == 1)
        #expect(report.targetStatuses[0].path == root.path)
        #expect(report.targetStatuses[0].state == .scanned)
    }

    @Test func scanRespectsExclusions() async throws {
        let fileManager = FileManager.default
        let root = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fileManager.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: root) }

        let excludedDirectory = root.appendingPathComponent("Excluded", isDirectory: true)
        try fileManager.createDirectory(at: excludedDirectory, withIntermediateDirectories: true)
        let excludedFile = excludedDirectory.appendingPathComponent("old.log")
        try Data(repeating: 0x1, count: 6 * 1024 * 1024).write(to: excludedFile)

        let orchestrator = ScanOrchestrator(
            fileManager: fileManager,
            maxItemsPerDirectory: 50,
            scanTargets: [(root, .logs, "test-exclusion")]
        )

        let report = await orchestrator.scanCandidates(
            configuration: ScanConfiguration(mode: .deep, excludedPathPrefixes: [excludedDirectory.path])
        )
        #expect(report.candidates.isEmpty)
    }
}
