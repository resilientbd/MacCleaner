import SwiftUI
import Combine

@MainActor
final class UpdatesModuleViewModel: ObservableObject {
    @Published var status: UpdateStatus?
    @Published var loading = false

    private let checkUpdatesUseCase: CheckUpdatesUseCase

    init(checkUpdatesUseCase: CheckUpdatesUseCase) {
        self.checkUpdatesUseCase = checkUpdatesUseCase
    }

    func checkForUpdates() async {
        loading = true
        status = await checkUpdatesUseCase.execute()
        loading = false
    }
}

struct UpdatesModuleView: View {
    @StateObject private var viewModel: UpdatesModuleViewModel
    let onStatusChange: (UpdateStatus?) -> Void

    init(
        onStatusChange: @escaping (UpdateStatus?) -> Void,
        viewModel: @autoclosure @escaping () -> UpdatesModuleViewModel
    ) {
        self.onStatusChange = onStatusChange
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Updates")
                    .font(.title2.bold())
                Spacer()
                Button(viewModel.loading ? "Checking..." : "Check Updates") {
                    Task {
                        await viewModel.checkForUpdates()
                        onStatusChange(viewModel.status)
                    }
                }
                .disabled(viewModel.loading)
            }

            if let status = viewModel.status {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Version: \(status.appVersion) (\(status.buildNumber))")
                    Text(status.selfUpdateChannelReady ? "Self-updater ready" : "Self-updater setup pending")
                    Text(status.message).foregroundStyle(.secondary)
                    Text("Last checked: \(AppFormatters.dateTime.string(from: status.checkedAt))")
                        .font(.caption)
                }
                .padding()
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                Text("No update status yet. Run a check.")
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
    }
}
