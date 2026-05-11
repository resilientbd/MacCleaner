import SwiftUI
import Combine

@MainActor
final class ScanModuleViewModel: ObservableObject {
    @Published var candidates: [CleanupCandidate] = []
    @Published var targetStatuses: [ScanTargetStatus] = []
    @Published var selectedMode: ScanMode = .full
    @Published var excludedPaths: [String] = []
    @Published var exclusionDraft = ""
    @Published var isScanning = false
    @Published var lastSummary: ScanSummary?

    private let runScanUseCase: RunScanUseCase

    init(runScanUseCase: RunScanUseCase) {
        self.runScanUseCase = runScanUseCase
    }

    func runScan() async {
        isScanning = true
        let report = await runScanUseCase.execute(
            configuration: ScanConfiguration(mode: selectedMode, excludedPathPrefixes: excludedPaths)
        )
        candidates = report.candidates
        targetStatuses = report.targetStatuses
        lastSummary = ScanSummary(
            generatedAt: Date(),
            totalCandidates: report.candidates.count,
            totalBytes: report.candidates.reduce(0) { $0 + $1.byteSize }
        )
        isScanning = false
    }

    var scannedCount: Int {
        targetStatuses.filter { $0.state == .scanned }.count
    }

    var deniedCount: Int {
        targetStatuses.filter { $0.state == .permissionDenied }.count
    }

    var missingCount: Int {
        targetStatuses.filter { $0.state == .missing }.count
    }

    func addExclusion() {
        let trimmed = exclusionDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !excludedPaths.contains(trimmed) else { return }
        excludedPaths.append(trimmed)
        exclusionDraft = ""
    }

    func removeExclusions(at offsets: IndexSet) {
        excludedPaths.remove(atOffsets: offsets)
    }
}

struct ScanModuleView: View {
    @StateObject private var viewModel: ScanModuleViewModel
    let onCandidatesChange: ([CleanupCandidate]) -> Void
    let onStatusChange: ([ScanTargetStatus]) -> Void

    init(
        onCandidatesChange: @escaping ([CleanupCandidate]) -> Void,
        onStatusChange: @escaping ([ScanTargetStatus]) -> Void,
        viewModel: @autoclosure @escaping () -> ScanModuleViewModel
    ) {
        self.onCandidatesChange = onCandidatesChange
        self.onStatusChange = onStatusChange
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Scan")
                    .font(.title2.bold())
                Spacer()
                Button(viewModel.isScanning ? "Scanning..." : "Run Scan") {
                    Task {
                        await viewModel.runScan()
                        onCandidatesChange(viewModel.candidates)
                        onStatusChange(viewModel.targetStatuses)
                    }
                }
                .accessibilityIdentifier("run-scan-button")
                .disabled(viewModel.isScanning)
            }

            Picker("Scan Mode", selection: $viewModel.selectedMode) {
                ForEach(ScanMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            GroupBox("Excluded Paths") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        TextField("e.g. /Users/yourname/Downloads/Keep", text: $viewModel.exclusionDraft)
                            .textFieldStyle(.roundedBorder)
                        Button("Add") {
                            viewModel.addExclusion()
                        }
                        .disabled(viewModel.exclusionDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }

                    if viewModel.excludedPaths.isEmpty {
                        Text("No exclusions configured.")
                            .foregroundStyle(.secondary)
                    } else {
                        List {
                            ForEach(viewModel.excludedPaths, id: \.self) { path in
                                Text(path).font(.caption)
                            }
                            .onDelete(perform: viewModel.removeExclusions)
                        }
                        .frame(minHeight: 70, maxHeight: 120)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let summary = viewModel.lastSummary {
                Text("Last scan: \(summary.totalCandidates) candidates, \(AppFormatters.byteCount.string(fromByteCount: summary.totalBytes))")
                    .foregroundStyle(.secondary)
            } else {
                Text("No scan has been run yet.")
                    .foregroundStyle(.secondary)
            }

            GroupBox("Scan Access Status") {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        statusBadge(title: "Scanned", count: viewModel.scannedCount, tint: .green)
                        statusBadge(title: "Denied", count: viewModel.deniedCount, tint: .orange)
                        statusBadge(title: "Missing", count: viewModel.missingCount, tint: .secondary)
                    }

                    if viewModel.targetStatuses.isEmpty {
                        Text("Run scan to check path accessibility.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(viewModel.targetStatuses) { status in
                            let statusLabel = "\(status.category.rawValue): \(status.state.rawValue)"
                            VStack(alignment: .leading, spacing: 2) {
                                Text(statusLabel)
                                    .font(.subheadline)
                                Text("\(status.path) • \(status.details)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            List(viewModel.candidates) { item in
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.path).lineLimit(1)
                    Text("\(item.category.rawValue) • \(AppFormatters.byteCount.string(fromByteCount: item.byteSize))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
    }

    private func statusBadge(title: String, count: Int, tint: Color) -> some View {
        Text("\(title): \(count)")
            .font(.caption.bold())
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
            .background(tint.opacity(0.15))
            .foregroundStyle(tint)
            .clipShape(Capsule())
    }
}
