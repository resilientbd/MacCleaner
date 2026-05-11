import Foundation

struct UpdateCoordinator: UpdateRepositoryProtocol {
    func checkStatus() async -> UpdateStatus {
        let info = Bundle.main.infoDictionary
        let version = (info?["CFBundleShortVersionString"] as? String) ?? "1.0"
        let build = (info?["CFBundleVersion"] as? String) ?? "1"

        return UpdateStatus(
            appVersion: version,
            buildNumber: build,
            selfUpdateChannelReady: false,
            message: "Self-updater (Sparkle) integration is scaffolded and can be enabled in release packaging.",
            checkedAt: Date()
        )
    }
}
