import SwiftUI

enum AppTab: Int, CaseIterable {
    case counter = 0
    case workout = 1
    case settings = 2
    
    var title: String {
        switch self {
        case .counter: return "Counter"
        case .workout: return "Workout"
        case .settings: return "Settings"
        }
    }
    
    var icon: String {
        switch self {
        case .counter: return "plus.circle"
        case .workout: return "heart.circle"
        case .settings: return "gear.circle"
        }
    }
    
    var color: Color {
        switch self {
        case .counter: return .blue
        case .workout: return .red
        case .settings: return .gray
        }
    }
}

@MainActor
class TabManager: ObservableObject {
    @Published var selectedTab: AppTab = .counter
    
    func selectTab(_ tab: AppTab) {
        selectedTab = tab
    }
}