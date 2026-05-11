import Foundation

enum ModuleRoute: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case scan = "Scan"
    case deepClean = "Deep Clean"
    case apps = "Apps"
    case updates = "Updates"
    case settings = "Settings"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .dashboard: return "rectangle.grid.2x2"
        case .scan: return "magnifyingglass"
        case .deepClean: return "trash.circle"
        case .apps: return "app.connected.to.app.below.fill"
        case .updates: return "arrow.triangle.2.circlepath"
        case .settings: return "gearshape"
        }
    }
}
