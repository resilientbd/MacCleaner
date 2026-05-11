import SwiftUI
import Combine

@MainActor
final class AppsModuleViewModel: ObservableObject {
    @Published var installedApps: [InstalledApp] = []
    @Published var selectedApp: InstalledApp?
    @Published var preview: AppUninstallPreview?
    @Published var uninstallMode: CleanupMode = .moveToTrash
    @Published var uninstallResults: [CleanupExecutionResult] = []
    @Published var loading = false

    private let fetchInstalledAppsUseCase: FetchInstalledAppsUseCase
    private let buildUninstallPreviewUseCase: BuildUninstallPreviewUseCase
    private let uninstallAppUseCase: UninstallAppUseCase

    init(
        fetchInstalledAppsUseCase: FetchInstalledAppsUseCase,
        buildUninstallPreviewUseCase: BuildUninstallPreviewUseCase,
        uninstallAppUseCase: UninstallAppUseCase
    ) {
        self.fetchInstalledAppsUseCase = fetchInstalledAppsUseCase
        self.buildUninstallPreviewUseCase = buildUninstallPreviewUseCase
        self.uninstallAppUseCase = uninstallAppUseCase
    }

    func loadInstalledApps() async {
        loading = true
        installedApps = await fetchInstalledAppsUseCase.execute()
        loading = false
    }

    func buildPreview() async {
        guard let selectedApp else { return }
        preview = await buildUninstallPreviewUseCase.execute(for: selectedApp)
    }

    func uninstall() async {
        guard let preview else { return }
        uninstallResults = await uninstallAppUseCase.execute(preview: preview, mode: uninstallMode)
    }
}

struct AppsModuleView: View {
    @StateObject private var viewModel: AppsModuleViewModel
    let onAppCountChange: (Int) -> Void

    init(
        onAppCountChange: @escaping (Int) -> Void,
        viewModel: @autoclosure @escaping () -> AppsModuleViewModel
    ) {
        self.onAppCountChange = onAppCountChange
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Apps")
                    .font(.title2.bold())
                Spacer()
                Button(viewModel.loading ? "Loading..." : "Refresh Apps") {
                    Task {
                        await viewModel.loadInstalledApps()
                        onAppCountChange(viewModel.installedApps.count)
                    }
                }
                .disabled(viewModel.loading)
            }

            HStack(alignment: .top, spacing: 12) {
                List(selection: $viewModel.selectedApp) {
                    ForEach(viewModel.installedApps) { app in
                        VStack(alignment: .leading) {
                            Text(app.name)
                            Text(AppFormatters.byteCount.string(fromByteCount: app.sizeInBytes))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .tag(app as InstalledApp?)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Uninstall Preview")
                        .font(.headline)
                    HStack {
                        Button("Generate Preview") {
                            Task { await viewModel.buildPreview() }
                        }
                        .disabled(viewModel.selectedApp == nil)

                        Picker("Mode", selection: $viewModel.uninstallMode) {
                            Text(CleanupMode.moveToTrash.rawValue).tag(CleanupMode.moveToTrash)
                            Text(CleanupMode.permanentDelete.rawValue).tag(CleanupMode.permanentDelete)
                        }
                        .frame(width: 260)
                    }

                    if let preview = viewModel.preview {
                        Text("Files detected: \(preview.relatedFiles.count)")
                        Text("Estimated reclaim: \(AppFormatters.byteCount.string(fromByteCount: preview.estimatedBytes))")
                            .foregroundStyle(.secondary)
                        Button("Uninstall Selected App") {
                            Task { await viewModel.uninstall() }
                        }
                    } else {
                        Text("Select an app and generate preview.")
                            .foregroundStyle(.secondary)
                    }

                    List(viewModel.uninstallResults) { result in
                        Text("\(result.wasDeleted ? "Done" : "Skipped"): \(result.candidate.path)")
                            .font(.caption)
                            .lineLimit(1)
                    }
                }
                .frame(minWidth: 340)
            }
        }
        .padding()
        .task {
            guard viewModel.installedApps.isEmpty else { return }
            await viewModel.loadInstalledApps()
            onAppCountChange(viewModel.installedApps.count)
        }
    }
}
