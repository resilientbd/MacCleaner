import SwiftUI
import AppKit

struct FullDiskAccessGuideView: View {
    private let settingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Full Disk Access Guide")
                .font(.headline)
            Text("1. Open System Settings.")
            Text("2. Go to Privacy & Security -> Full Disk Access.")
            Text("3. Enable access for MacCleaner.")
            Text("This must be enabled manually by the user.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("Open Full Disk Access Settings") {
                guard let settingsURL else { return }
                NSWorkspace.shared.open(settingsURL)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
