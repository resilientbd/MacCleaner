import SwiftUI

struct SettingsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FullDiskAccessGuideView()

                GroupBox("Safety Defaults") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Deep Clean default mode: Dry Run")
                        Text("Recommended mode: Move to Trash")
                        Text("Protected system paths are never deleted")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                GroupBox("Scan Permissions") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("For broad system scan access, use a direct-download build without App Sandbox.")
                        Text("If sandbox is enabled, scans can be limited to user-selected files and accessible home directories.")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding()
        }
    }
}
