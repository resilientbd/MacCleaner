import SwiftUI
import Combine

@MainActor
final class DeepCleanModuleViewModel: ObservableObject {
    @Published var selectedMode: CleanupMode = .dryRun
    @Published var results: [CleanupExecutionResult] = []
    @Published var isRunning = false

    private let deepCleanUseCase: DeepCleanUseCase

    init(deepCleanUseCase: DeepCleanUseCase) {
        self.deepCleanUseCase = deepCleanUseCase
    }

    func run(candidates: [CleanupCandidate]) async {
        isRunning = true
        results = await deepCleanUseCase.execute(candidates: candidates, mode: selectedMode)
        isRunning = false
    }
}

struct DeepCleanModuleView: View {
    @StateObject private var viewModel: DeepCleanModuleViewModel
    let candidates: [CleanupCandidate]

    init(candidates: [CleanupCandidate], viewModel: @autoclosure @escaping () -> DeepCleanModuleViewModel) {
        self.candidates = candidates
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Deep Clean")
                .font(.title2.bold())

            Picker("Mode", selection: $viewModel.selectedMode) {
                ForEach(CleanupMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            Text("Safety note: start with Dry Run, then Move to Trash. Permanent Delete should only be used when fully reviewed.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Text("Candidates ready: \(candidates.count)")
                Spacer()
                Button(viewModel.isRunning ? "Running..." : "Execute Deep Clean") {
                    Task { await viewModel.run(candidates: candidates) }
                }
                .accessibilityIdentifier("execute-deep-clean-button")
                .disabled(candidates.isEmpty || viewModel.isRunning)
            }

            List(viewModel.results) { result in
                VStack(alignment: .leading, spacing: 4) {
                    Text(result.candidate.path).lineLimit(1)
                    Text(result.wasDeleted ? "Success: \(result.message)" : "Skipped/Failed: \(result.message)")
                        .font(.caption)
                        .foregroundStyle(result.wasDeleted ? .green : .secondary)
                }
            }
        }
        .padding()
    }
}
