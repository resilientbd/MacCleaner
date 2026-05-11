import Foundation

struct SafetyPolicy {
    private let blockedPrefixes: [String] = [
        "/System",
        "/usr",
        "/bin",
        "/sbin",
        "/private/var/db",
        "/private/etc",
        "/Applications/Utilities"
    ]

    func canDelete(path: String) -> Bool {
        let normalized = URL(fileURLWithPath: path).standardizedFileURL.path
        return !blockedPrefixes.contains { normalized.hasPrefix($0) }
    }

    func isSupportedCategory(_ category: CleanupCategory) -> Bool {
        CleanupCategory.allCases.contains(category)
    }
}
