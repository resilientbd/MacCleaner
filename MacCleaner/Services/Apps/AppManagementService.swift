import Foundation

struct AppManagementService: AppRepositoryProtocol {
    private let fileManager: FileManager
    private let logger: AuditLogging
    private let searchRoots: [URL]

    init(
        fileManager: FileManager = .default,
        logger: AuditLogging = AuditLogger(),
        searchRoots: [URL] = [
            URL(fileURLWithPath: "/Applications"),
            URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Applications")
        ]
    ) {
        self.fileManager = fileManager
        self.logger = logger
        self.searchRoots = searchRoots
    }

    func fetchInstalledApps() async -> [InstalledApp] {
        var installedApps: [InstalledApp] = []
        for root in searchRoots where fileManager.fileExists(atPath: root.path) {
            guard let contents = try? fileManager.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else {
                continue
            }

            for url in contents where url.pathExtension == "app" {
                installedApps.append(buildInstalledApp(from: url))
            }
        }

        return installedApps.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func buildUninstallPreview(for app: InstalledApp) async -> AppUninstallPreview {
        let bundleName = app.name.replacingOccurrences(of: ".app", with: "")
        let bundleID = app.bundleIdentifier ?? ""

        let probes: [(String, CleanupCategory)] = [
            ("Library/Application Support/\(bundleName)", .appLeftovers),
            ("Library/Caches/\(bundleID)", .appLeftovers),
            ("Library/Caches/\(bundleName)", .appLeftovers),
            ("Library/Preferences/\(bundleID).plist", .appLeftovers),
            ("Library/Logs/\(bundleName)", .appLeftovers),
            ("Library/Saved Application State/\(bundleID).savedState", .appLeftovers)
        ]

        var relatedFiles = [
            CleanupCandidate(
                path: app.appURL.path,
                category: .appLeftovers,
                byteSize: app.sizeInBytes,
                reason: "Primary app bundle"
            )
        ]

        for (relativePath, category) in probes {
            let url = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(relativePath)
            guard fileManager.fileExists(atPath: url.path) else { continue }
            relatedFiles.append(
                CleanupCandidate(
                    path: url.path,
                    category: category,
                    byteSize: directorySize(at: url),
                    reason: "Detected leftover for \(bundleName)"
                )
            )
        }

        let estimatedBytes = relatedFiles.reduce(0) { $0 + $1.byteSize }
        return AppUninstallPreview(app: app, relatedFiles: relatedFiles, estimatedBytes: estimatedBytes)
    }

    func uninstall(_ preview: AppUninstallPreview, mode: CleanupMode, safetyPolicy: SafetyPolicy) async -> [CleanupExecutionResult] {
        let deepCleaner = DeepCleanEngine(fileManager: fileManager, logger: logger)
        return await deepCleaner.execute(candidates: preview.relatedFiles, mode: mode, safetyPolicy: safetyPolicy)
    }

    private func buildInstalledApp(from appURL: URL) -> InstalledApp {
        let name = appURL.lastPathComponent
        let bundle = Bundle(url: appURL)
        let bundleIdentifier = bundle?.bundleIdentifier
        let resourceValues = try? appURL.resourceValues(forKeys: [.contentModificationDateKey])
        return InstalledApp(
            name: name,
            bundleIdentifier: bundleIdentifier,
            appURL: appURL,
            sizeInBytes: directorySize(at: appURL),
            lastModifiedAt: resourceValues?.contentModificationDate
        )
    }

    private func directorySize(at url: URL) -> Int64 {
        var total: Int64 = 0
        if let enumerator = fileManager.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey]) {
            for case let fileURL as URL in enumerator {
                guard let values = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                      values.isRegularFile == true else { continue }
                total += Int64(values.fileSize ?? 0)
            }
        }
        return total
    }
}
