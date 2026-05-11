import Foundation

struct DeepCleanEngine: CleanupRepositoryProtocol {
    private let fileManager: FileManager
    private let logger: AuditLogging

    init(fileManager: FileManager = .default, logger: AuditLogging = AuditLogger()) {
        self.fileManager = fileManager
        self.logger = logger
    }

    func execute(
        candidates: [CleanupCandidate],
        mode: CleanupMode,
        safetyPolicy: SafetyPolicy
    ) async -> [CleanupExecutionResult] {
        var results: [CleanupExecutionResult] = []
        logger.log("Deep clean started with mode \(mode.rawValue), candidates \(candidates.count)")

        for candidate in candidates {
            if !safetyPolicy.isSupportedCategory(candidate.category) || !safetyPolicy.canDelete(path: candidate.path) {
                let blockedResult = CleanupExecutionResult(
                    candidate: candidate,
                    wasDeleted: false,
                    message: "Blocked by safety policy"
                )
                logger.log("Blocked: \(candidate.path)")
                results.append(blockedResult)
                continue
            }

            switch mode {
            case .dryRun:
                results.append(
                    CleanupExecutionResult(
                        candidate: candidate,
                        wasDeleted: false,
                        message: "Dry run - no deletion performed"
                    )
                )
            case .moveToTrash:
                results.append(moveToTrash(candidate: candidate))
            case .permanentDelete:
                results.append(permanentlyDelete(candidate: candidate))
            }
        }

        logger.log("Deep clean completed, successful operations: \(results.filter { $0.wasDeleted }.count)")
        return results
    }

    private func moveToTrash(candidate: CleanupCandidate) -> CleanupExecutionResult {
        let targetURL = URL(fileURLWithPath: candidate.path)
        do {
            var resultingItemURL: NSURL?
            try fileManager.trashItem(at: targetURL, resultingItemURL: &resultingItemURL)
            logger.log("Moved to trash: \(candidate.path)")
            return CleanupExecutionResult(candidate: candidate, wasDeleted: true, message: "Moved to Trash")
        } catch {
            logger.log("Trash failed for \(candidate.path): \(error.localizedDescription)")
            return CleanupExecutionResult(candidate: candidate, wasDeleted: false, message: error.localizedDescription)
        }
    }

    private func permanentlyDelete(candidate: CleanupCandidate) -> CleanupExecutionResult {
        let targetURL = URL(fileURLWithPath: candidate.path)
        do {
            try fileManager.removeItem(at: targetURL)
            logger.log("Deleted permanently: \(candidate.path)")
            return CleanupExecutionResult(candidate: candidate, wasDeleted: true, message: "Permanently deleted")
        } catch {
            logger.log("Delete failed for \(candidate.path): \(error.localizedDescription)")
            return CleanupExecutionResult(candidate: candidate, wasDeleted: false, message: error.localizedDescription)
        }
    }
}
