import Foundation

final class AppContainer {
    let safetyPolicy = SafetyPolicy()
    let scanUseCase: RunScanUseCase
    let deepCleanUseCase: DeepCleanUseCase
    let fetchInstalledAppsUseCase: FetchInstalledAppsUseCase
    let buildUninstallPreviewUseCase: BuildUninstallPreviewUseCase
    let uninstallAppUseCase: UninstallAppUseCase
    let checkUpdatesUseCase: CheckUpdatesUseCase

    init() {
        let logger = AuditLogger()
        let scanRepository = ScanOrchestrator()
        let cleanupRepository = DeepCleanEngine(logger: logger)
        let appsRepository = AppManagementService(logger: logger)
        let updatesRepository = UpdateCoordinator()

        self.scanUseCase = RunScanUseCase(repository: scanRepository)
        self.deepCleanUseCase = DeepCleanUseCase(repository: cleanupRepository, safetyPolicy: safetyPolicy)
        self.fetchInstalledAppsUseCase = FetchInstalledAppsUseCase(repository: appsRepository)
        self.buildUninstallPreviewUseCase = BuildUninstallPreviewUseCase(repository: appsRepository)
        self.uninstallAppUseCase = UninstallAppUseCase(repository: appsRepository, safetyPolicy: safetyPolicy)
        self.checkUpdatesUseCase = CheckUpdatesUseCase(repository: updatesRepository)
    }
}
