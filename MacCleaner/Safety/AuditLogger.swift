import Foundation

protocol AuditLogging {
    func log(_ message: String)
}

final class AuditLogger: AuditLogging {
    private let logsDirectoryURL: URL
    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
        let supportDirectory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        self.logsDirectoryURL = supportDirectory.appendingPathComponent("MacCleaner/Logs", isDirectory: true)
    }

    func log(_ message: String) {
        do {
            try fileManager.createDirectory(at: logsDirectoryURL, withIntermediateDirectories: true)
            let fileURL = logsDirectoryURL.appendingPathComponent("audit.log")
            let timestamp = ISO8601DateFormatter().string(from: Date())
            let line = "[\(timestamp)] \(message)\n"
            if fileManager.fileExists(atPath: fileURL.path) {
                let handle = try FileHandle(forWritingTo: fileURL)
                defer { try? handle.close() }
                try handle.seekToEnd()
                if let data = line.data(using: .utf8) {
                    try handle.write(contentsOf: data)
                }
            } else {
                try line.write(to: fileURL, atomically: true, encoding: .utf8)
            }
        } catch {
            // No-op: logging should never block cleanup execution.
        }
    }
}
