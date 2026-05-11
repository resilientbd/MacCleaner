//
//  ContentView.swift
//  MacCleaner
//
//  Created by Sk Faisal on 11/5/26.
//

import SwiftUI

struct ContentView: View {
    @State private var selectedRoute: ModuleRoute
    @State private var currentScanCandidates: [CleanupCandidate] = []
    @State private var currentScanStatuses: [ScanTargetStatus] = []
    @State private var appsCount: Int = 0
    @State private var updateStatus: UpdateStatus?
    @State private var isSmartCareRunning = false
    @State private var smartCareSummary: String?
    @State private var smartCareExecutionSummary: String?
    @State private var safeCleanupSummary: String?

    private let container: AppContainer

    init(container: AppContainer = AppContainer()) {
        let requestedRoute = ProcessInfo.processInfo.environment["MACCLEANER_INITIAL_ROUTE"]
            .flatMap { ModuleRoute(rawValue: $0) } ?? .dashboard
        _selectedRoute = State(initialValue: requestedRoute)
        self.container = container
    }

    var body: some View {
        NavigationSplitView {
            List(ModuleRoute.allCases, selection: $selectedRoute) { route in
                HStack {
                    Image(systemName: route.systemImage)
                    Text(route.rawValue)
                }
                .accessibilityIdentifier("route-\(route.rawValue)")
                    .tag(route)
            }
            .navigationTitle("MacCleaner")
        } detail: {
            switch selectedRoute {
            case .dashboard:
                DashboardView(
                    candidates: currentScanCandidates,
                    appsCount: appsCount,
                    lastUpdateCheck: updateStatus,
                    scanStatuses: currentScanStatuses,
                    isSmartCareRunning: isSmartCareRunning,
                    smartCareSummary: smartCareSummary,
                    smartCareExecutionSummary: smartCareExecutionSummary,
                    safeCleanupSummary: safeCleanupSummary,
                    onRunSmartCare: runSmartCare,
                    onRunSmartCareExecute: runSmartCareExecute,
                    onReviewDeepClean: { selectedRoute = .deepClean },
                    onExecuteSafeCleanup: executeSafeCleanup
                )
            case .scan:
                ScanModuleView(
                    onCandidatesChange: { currentScanCandidates = $0 },
                    onStatusChange: { currentScanStatuses = $0 },
                    viewModel: ScanModuleViewModel(runScanUseCase: container.scanUseCase)
                )
            case .deepClean:
                DeepCleanModuleView(
                    candidates: currentScanCandidates,
                    viewModel: DeepCleanModuleViewModel(deepCleanUseCase: container.deepCleanUseCase)
                )
            case .apps:
                AppsModuleView(
                    onAppCountChange: { appsCount = $0 },
                    viewModel: AppsModuleViewModel(
                        fetchInstalledAppsUseCase: container.fetchInstalledAppsUseCase,
                        buildUninstallPreviewUseCase: container.buildUninstallPreviewUseCase,
                        uninstallAppUseCase: container.uninstallAppUseCase
                    )
                )
            case .updates:
                UpdatesModuleView(
                    onStatusChange: { updateStatus = $0 },
                    viewModel: UpdatesModuleViewModel(checkUpdatesUseCase: container.checkUpdatesUseCase)
                )
            case .settings:
                SettingsView()
            }
        }
    }

    private func runSmartCare() async {
        isSmartCareRunning = true
        defer { isSmartCareRunning = false }
        smartCareExecutionSummary = nil
        safeCleanupSummary = nil

        let report = await container.scanUseCase.execute(configuration: .default)
        currentScanCandidates = report.candidates
        currentScanStatuses = report.targetStatuses

        let deniedCount = report.targetStatuses.filter { $0.state == .permissionDenied }.count
        let totalBytes = report.candidates.reduce(0) { $0 + $1.byteSize }
        let reclaimable = AppFormatters.byteCount.string(fromByteCount: totalBytes)

        if report.candidates.isEmpty {
            smartCareSummary = deniedCount > 0
                ? "No cleanup candidates found. \(deniedCount) scan target(s) are permission-blocked; grant Full Disk Access and scan again."
                : "No actionable cleanup candidates found. Your Mac currently looks healthy."
            return
        }

        let modeRecommendation: String = totalBytes > 2 * 1024 * 1024 * 1024
            ? "Start with Dry Run, then Move to Trash in Deep Clean."
            : "Run Dry Run and review before deleting."

        smartCareSummary = "Found \(report.candidates.count) candidate(s), estimated reclaimable space \(reclaimable). \(modeRecommendation)"
        if deniedCount > 0 {
            smartCareSummary?.append(" Also \(deniedCount) target(s) were blocked by permissions.")
        }
    }

    private func runSmartCareExecute() async {
        isSmartCareRunning = true
        defer { isSmartCareRunning = false }
        safeCleanupSummary = nil

        let report = await container.scanUseCase.execute(configuration: .default)
        currentScanCandidates = report.candidates
        currentScanStatuses = report.targetStatuses
        smartCareSummary = nil

        guard !report.candidates.isEmpty else {
            let deniedCount = report.targetStatuses.filter { $0.state == .permissionDenied }.count
            smartCareExecutionSummary = deniedCount > 0
                ? "Execute skipped: no candidates found and \(deniedCount) scan target(s) are permission blocked."
                : "Execute skipped: no candidates were found."
            return
        }

        let dryRunResults = await container.deepCleanUseCase.execute(candidates: report.candidates, mode: .dryRun)
        let blocked = dryRunResults.filter { $0.message.contains("Blocked by safety policy") }
        let evaluable = report.candidates.count - blocked.count
        let blockedBytes = blocked.reduce(0) { $0 + $1.candidate.byteSize }
        let candidateBytes = report.candidates.reduce(0) { $0 + $1.byteSize }
        let candidateText = AppFormatters.byteCount.string(fromByteCount: candidateBytes)
        let blockedText = AppFormatters.byteCount.string(fromByteCount: blockedBytes)

        smartCareExecutionSummary = "Dry run complete: evaluated \(report.candidates.count) candidate(s) (\(candidateText)). \(evaluable) candidate(s) are eligible for cleanup, \(blocked.count) blocked by safety policy (\(blockedText)). Review in Deep Clean before deleting."
    }

    private func executeSafeCleanup() async {
        guard !currentScanCandidates.isEmpty else {
            safeCleanupSummary = "Safe cleanup skipped: no candidates are currently loaded."
            return
        }

        isSmartCareRunning = true
        defer { isSmartCareRunning = false }

        let results = await container.deepCleanUseCase.execute(
            candidates: currentScanCandidates,
            mode: .moveToTrash
        )

        let movedToTrash = results.filter { $0.wasDeleted }
        let blockedOrFailed = results.filter { !$0.wasDeleted }
        let movedBytes = movedToTrash.reduce(0) { $0 + $1.candidate.byteSize }
        let blockedBytes = blockedOrFailed.reduce(0) { $0 + $1.candidate.byteSize }

        safeCleanupSummary = "Safe cleanup finished: moved \(movedToTrash.count) item(s) to Trash (\(AppFormatters.byteCount.string(fromByteCount: movedBytes))). Blocked/failed: \(blockedOrFailed.count) item(s) (\(AppFormatters.byteCount.string(fromByteCount: blockedBytes)))."

        // Keep only unresolved candidates in memory for next review pass.
        currentScanCandidates = blockedOrFailed.map(\.candidate)
    }
}

#Preview {
    ContentView()
}
