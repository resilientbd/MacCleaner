import Foundation

protocol ScanRepositoryProtocol {
    func scanCandidates(configuration: ScanConfiguration) async -> ScanReport
}

protocol CleanupRepositoryProtocol {
    func execute(
        candidates: [CleanupCandidate],
        mode: CleanupMode,
        safetyPolicy: SafetyPolicy
    ) async -> [CleanupExecutionResult]
}

protocol AppRepositoryProtocol {
    func fetchInstalledApps() async -> [InstalledApp]
    func buildUninstallPreview(for app: InstalledApp) async -> AppUninstallPreview
    func uninstall(_ preview: AppUninstallPreview, mode: CleanupMode, safetyPolicy: SafetyPolicy) async -> [CleanupExecutionResult]
}

protocol UpdateRepositoryProtocol {
    func checkStatus() async -> UpdateStatus
}

struct RunScanUseCase {
    private let repository: ScanRepositoryProtocol

    init(repository: ScanRepositoryProtocol) {
        self.repository = repository
    }

    func execute(configuration: ScanConfiguration) async -> ScanReport {
        await repository.scanCandidates(configuration: configuration)
    }
}

struct DeepCleanUseCase {
    private let repository: CleanupRepositoryProtocol
    private let safetyPolicy: SafetyPolicy

    init(repository: CleanupRepositoryProtocol, safetyPolicy: SafetyPolicy) {
        self.repository = repository
        self.safetyPolicy = safetyPolicy
    }

    func execute(candidates: [CleanupCandidate], mode: CleanupMode) async -> [CleanupExecutionResult] {
        await repository.execute(candidates: candidates, mode: mode, safetyPolicy: safetyPolicy)
    }
}

struct FetchInstalledAppsUseCase {
    private let repository: AppRepositoryProtocol

    init(repository: AppRepositoryProtocol) {
        self.repository = repository
    }

    func execute() async -> [InstalledApp] {
        await repository.fetchInstalledApps()
    }
}

struct BuildUninstallPreviewUseCase {
    private let repository: AppRepositoryProtocol

    init(repository: AppRepositoryProtocol) {
        self.repository = repository
    }

    func execute(for app: InstalledApp) async -> AppUninstallPreview {
        await repository.buildUninstallPreview(for: app)
    }
}

struct UninstallAppUseCase {
    private let repository: AppRepositoryProtocol
    private let safetyPolicy: SafetyPolicy

    init(repository: AppRepositoryProtocol, safetyPolicy: SafetyPolicy) {
        self.repository = repository
        self.safetyPolicy = safetyPolicy
    }

    func execute(preview: AppUninstallPreview, mode: CleanupMode) async -> [CleanupExecutionResult] {
        await repository.uninstall(preview, mode: mode, safetyPolicy: safetyPolicy)
    }
}

struct CheckUpdatesUseCase {
    private let repository: UpdateRepositoryProtocol

    init(repository: UpdateRepositoryProtocol) {
        self.repository = repository
    }

    func execute() async -> UpdateStatus {
        await repository.checkStatus()
    }
}
