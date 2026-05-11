import SwiftUI
import AppKit

struct DashboardView: View {
    let candidates: [CleanupCandidate]
    let appsCount: Int
    let lastUpdateCheck: UpdateStatus?
    let scanStatuses: [ScanTargetStatus]
    let isSmartCareRunning: Bool
    let smartCareSummary: String?
    let smartCareExecutionSummary: String?
    let safeCleanupSummary: String?
    let onRunSmartCare: () async -> Void
    let onRunSmartCareExecute: () async -> Void
    let onReviewDeepClean: () -> Void
    let onExecuteSafeCleanup: () async -> Void

    @State private var showSafeCleanupConfirmation = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("MacCleaner Dashboard")
                .font(.title.bold())

            HStack(spacing: 16) {
                metricCard(
                    title: "Cleanup Candidates",
                    value: "\(candidates.count)",
                    subtitle: AppFormatters.byteCount.string(fromByteCount: candidates.reduce(0) { $0 + $1.byteSize })
                )
                metricCard(
                    title: "Installed Apps",
                    value: "\(appsCount)",
                    subtitle: "Managed uninstall inventory"
                )
                metricCard(
                    title: "Update Status",
                    value: lastUpdateCheck?.selfUpdateChannelReady == true ? "Ready" : "Pending",
                    subtitle: lastUpdateCheck.map { AppFormatters.dateTime.string(from: $0.checkedAt) } ?? "Not checked"
                )
            }

            Text("Smart Care")
                .font(.headline)
            Text("Run Scan first, review results, then perform Deep Clean in dry run mode before deleting files.")
                .foregroundStyle(.secondary)
            HStack(spacing: 10) {
                Button(isSmartCareRunning ? "Running Smart Care..." : "Run Smart Care") {
                    Task { await onRunSmartCare() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isSmartCareRunning)

                Button(isSmartCareRunning ? "Running Execute..." : "Smart Care Execute (Dry Run)") {
                    Task { await onRunSmartCareExecute() }
                }
                .buttonStyle(.bordered)
                .disabled(isSmartCareRunning)

                Button("Review In Deep Clean") {
                    onReviewDeepClean()
                }
                .buttonStyle(.bordered)
                .disabled(candidates.isEmpty)

                Button("Execute Safe Cleanup") {
                    showSafeCleanupConfirmation = true
                }
                .buttonStyle(.bordered)
                .disabled(candidates.isEmpty || isSmartCareRunning)
            }

            if let smartCareSummary {
                GroupBox("Smart Care Recommendation") {
                    Text(smartCareSummary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            if let smartCareExecutionSummary {
                GroupBox("Smart Care Execute Report") {
                    Text(smartCareExecutionSummary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            if let safeCleanupSummary {
                GroupBox("Safe Cleanup Report") {
                    Text(safeCleanupSummary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            permissionHealthPanel
            Spacer()
        }
        .padding()
        .confirmationDialog(
            "Execute Safe Cleanup?",
            isPresented: $showSafeCleanupConfirmation,
            titleVisibility: .visible
        ) {
            Button("Move to Trash") {
                Task { await onExecuteSafeCleanup() }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will run cleanup in Move to Trash mode for current candidates. Review excluded paths and scan results first.")
        }
    }

    private func metricCard(title: String, value: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            Text(value).font(.largeTitle.bold())
            Text(subtitle).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private var permissionHealthPanel: some View {
        let denied = scanStatuses.filter { $0.state == .permissionDenied }
        let missing = scanStatuses.filter { $0.state == .missing }
        let scanned = scanStatuses.filter { $0.state == .scanned }

        GroupBox("Permission Health") {
            VStack(alignment: .leading, spacing: 8) {
                if scanStatuses.isEmpty {
                    Text("No permission health data yet. Run a scan to assess access readiness.")
                        .foregroundStyle(.secondary)
                } else if denied.isEmpty {
                    Text("Scan access is healthy. \(scanned.count) target(s) scanned.")
                        .foregroundStyle(.green)
                    if !missing.isEmpty {
                        Text("\(missing.count) target(s) were not found on this Mac.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("Some scan targets are blocked by permissions.")
                        .foregroundStyle(.orange)
                    ForEach(denied.prefix(3)) { item in
                        Text("• \(item.category.rawValue): \(item.path)")
                            .font(.caption)
                    }
                    Button("Open Full Disk Access Settings") {
                        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") else { return }
                        NSWorkspace.shared.open(url)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
