import Foundation

struct InstalledApp: Identifiable, Hashable {
    var id: String { bundleIdentifier ?? appURL.path }
    let name: String
    let bundleIdentifier: String?
    let appURL: URL
    let sizeInBytes: Int64
    let lastModifiedAt: Date?
}

struct AppUninstallPreview: Hashable {
    let app: InstalledApp
    let relatedFiles: [CleanupCandidate]
    let estimatedBytes: Int64
}

struct UpdateStatus: Hashable {
    let appVersion: String
    let buildNumber: String
    let selfUpdateChannelReady: Bool
    let message: String
    let checkedAt: Date
}
