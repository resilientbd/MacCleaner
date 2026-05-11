import Foundation

struct ScanOrchestrator: ScanRepositoryProtocol {
    private let fileManager: FileManager
    private let maxItemsPerDirectory: Int
    private let scanTargets: [(URL, CleanupCategory, String)]

    init(
        fileManager: FileManager = .default,
        maxItemsPerDirectory: Int = 600,
        scanTargets: [(URL, CleanupCategory, String)]? = nil
    ) {
        self.fileManager = fileManager
        self.maxItemsPerDirectory = maxItemsPerDirectory
        self.scanTargets = scanTargets ?? [
            (URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Caches"), .userCaches, "Removable cache files"),
            (URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Logs"), .logs, "Old log files"),
            (URL(fileURLWithPath: NSTemporaryDirectory()), .temporaryFiles, "Temporary files"),
            (URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Downloads"), .downloads, "Large or stale downloads"),
            (URL(fileURLWithPath: "/Library/Caches"), .systemCaches, "System cache files")
        ]
    }

    func scanCandidates(configuration: ScanConfiguration) async -> ScanReport {
        let targets = targets(for: configuration.mode)
        let sizeThreshold = minimumSize(for: configuration.mode)
        let staleDays = staleDaysWindow(for: configuration.mode)

        var results: [CleanupCandidate] = []
        var statuses: [ScanTargetStatus] = []
        for (directory, category, reason) in targets {
            let (candidates, status) = scanDirectory(
                directory,
                category: category,
                reason: reason,
                staleDays: staleDays,
                sizeThreshold: sizeThreshold,
                excludedPathPrefixes: configuration.excludedPathPrefixes
            )
            results.append(contentsOf: candidates)
            statuses.append(status)
        }
        return ScanReport(
            candidates: results.sorted(by: { $0.byteSize > $1.byteSize }),
            targetStatuses: statuses
        )
    }

    private func scanDirectory(
        _ root: URL,
        category: CleanupCategory,
        reason: String,
        staleDays: Int,
        sizeThreshold: Int64,
        excludedPathPrefixes: [String]
    ) -> ([CleanupCandidate], ScanTargetStatus) {
        guard fileManager.fileExists(atPath: root.path) else {
            return ([], ScanTargetStatus(path: root.path, category: category, state: .missing, details: "Directory does not exist"))
        }

        var permissionErrors = 0
        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey, .isDirectoryKey, .fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles],
            errorHandler: { _, error in
                if (error as NSError).code == NSFileReadNoPermissionError {
                    permissionErrors += 1
                }
                return true
            }
        ) else {
            return ([], ScanTargetStatus(path: root.path, category: category, state: .permissionDenied, details: "Could not enumerate directory"))
        }

        let staleCutoff = Calendar.current.date(byAdding: .day, value: -staleDays, to: Date()) ?? Date()
        var candidates: [CleanupCandidate] = []

        while let item = enumerator.nextObject() as? URL, candidates.count < maxItemsPerDirectory {
            if isExcluded(path: item.path, exclusions: excludedPathPrefixes) {
                continue
            }

            guard let values = try? item.resourceValues(forKeys: [.isRegularFileKey, .isDirectoryKey, .fileSizeKey, .contentModificationDateKey]),
                  values.isRegularFile == true else { continue }

            let size = Int64(values.fileSize ?? 0)
            let isOldEnough = (values.contentModificationDate ?? .distantFuture) < staleCutoff
            let categoryThreshold = category == .downloads ? max(sizeThreshold, 20 * 1024 * 1024) : sizeThreshold
            guard size >= categoryThreshold || isOldEnough else { continue }

            candidates.append(
                CleanupCandidate(
                    path: item.path,
                    category: category,
                    byteSize: size,
                    reason: reason
                )
            )
        }

        let details = permissionErrors > 0
            ? "Scan completed with \(permissionErrors) restricted subpaths."
            : "Scan completed."
        return (candidates, ScanTargetStatus(path: root.path, category: category, state: .scanned, details: details))
    }

    private func targets(for mode: ScanMode) -> [(URL, CleanupCategory, String)] {
        switch mode {
        case .quick:
            return scanTargets.filter { $0.1 != .systemCaches }
        case .full, .deep:
            return scanTargets
        }
    }

    private func minimumSize(for mode: ScanMode) -> Int64 {
        switch mode {
        case .quick: return 4 * 1024 * 1024
        case .full: return 1 * 1024 * 1024
        case .deep: return 512 * 1024
        }
    }

    private func staleDaysWindow(for mode: ScanMode) -> Int {
        switch mode {
        case .quick: return 30
        case .full: return 14
        case .deep: return 7
        }
    }

    private func isExcluded(path: String, exclusions: [String]) -> Bool {
        let normalized = URL(fileURLWithPath: path).standardizedFileURL.path
        return exclusions.contains { exclusion in
            let exclusionPath = URL(fileURLWithPath: exclusion).standardizedFileURL.path
            return normalized.hasPrefix(exclusionPath)
        }
    }
}
