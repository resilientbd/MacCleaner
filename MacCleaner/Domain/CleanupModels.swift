import Foundation

enum CleanupCategory: String, CaseIterable, Codable, Hashable, Identifiable {
    case userCaches = "User Caches"
    case systemCaches = "System Caches"
    case logs = "Logs"
    case temporaryFiles = "Temporary Files"
    case downloads = "Stale Downloads"
    case appLeftovers = "App Leftovers"
    case largeFiles = "Large Files"

    var id: String { rawValue }
}

enum CleanupMode: String, CaseIterable, Codable, Hashable, Identifiable {
    case dryRun = "Dry Run"
    case moveToTrash = "Move to Trash"
    case permanentDelete = "Permanent Delete"

    var id: String { rawValue }
}

enum ScanMode: String, CaseIterable, Codable, Hashable, Identifiable {
    case quick = "Quick"
    case full = "Full"
    case deep = "Deep"

    var id: String { rawValue }
}

struct ScanConfiguration: Hashable {
    let mode: ScanMode
    let excludedPathPrefixes: [String]

    static let `default` = ScanConfiguration(mode: .full, excludedPathPrefixes: [])
}

struct CleanupCandidate: Identifiable, Codable, Hashable {
    let id: UUID
    let path: String
    let category: CleanupCategory
    let byteSize: Int64
    let reason: String
    let detectedAt: Date

    init(
        id: UUID = UUID(),
        path: String,
        category: CleanupCategory,
        byteSize: Int64,
        reason: String,
        detectedAt: Date = Date()
    ) {
        self.id = id
        self.path = path
        self.category = category
        self.byteSize = byteSize
        self.reason = reason
        self.detectedAt = detectedAt
    }
}

struct CleanupExecutionResult: Identifiable, Hashable {
    let id = UUID()
    let candidate: CleanupCandidate
    let wasDeleted: Bool
    let message: String
}

enum ScanTargetState: String, Hashable {
    case scanned = "Scanned"
    case missing = "Not Found"
    case permissionDenied = "Permission Denied"
}

struct ScanTargetStatus: Identifiable, Hashable {
    let id = UUID()
    let path: String
    let category: CleanupCategory
    let state: ScanTargetState
    let details: String
}

struct ScanReport: Hashable {
    let candidates: [CleanupCandidate]
    let targetStatuses: [ScanTargetStatus]
}

struct ScanSummary: Hashable {
    let generatedAt: Date
    let totalCandidates: Int
    let totalBytes: Int64
}
